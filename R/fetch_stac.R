#' Search a STAC API for items over an AOI and cache the item collection.
#'
#' Reads the API root and collection from registry/datasets.yaml (default
#' source "sentinel2_l2a", Earth Search). Saves the search result as GeoJSON
#' to data/raw/<source>/<aoi>/items_<start>_<end>.geojson and skips the search
#' if that file exists. Downloading assets is a separate, later step.
#'
#' @param bbox numeric c(xmin, ymin, xmax, ymax) in EPSG:4326
#' @param datetime interval "start/end"; bare dates (YYYY-MM-DD) are expanded to
#'   RFC3339 UTC day bounds
#' @return path to the cached item collection
fetch_stac <- function(bbox, datetime, aoi, source = "sentinel2_l2a",
                       limit = 500, refresh = FALSE, log = message) {
  stopifnot(is.numeric(bbox), length(bbox) == 4, is.character(datetime), nzchar(aoi))
  reg <- registry_get(source)
  api <- reg$endpoints$stac_api
  collection <- reg$endpoints$collection

  # Earth Search requires RFC3339; expand bare dates to the start or end of day (UTC).
  ends <- strsplit(datetime, "/")[[1]]
  if (length(ends) != 2) stop("datetime must be an interval 'start/end'.", call. = FALSE)
  is_date <- grepl("^\\d{4}-\\d{2}-\\d{2}$", ends)
  ends[1] <- if (is_date[1]) paste0(ends[1], "T00:00:00Z") else ends[1]
  ends[2] <- if (is_date[2]) paste0(ends[2], "T23:59:59Z") else ends[2]
  datetime <- paste(ends, collapse = "/")
  tag <- gsub("[^0-9]+", "", substr(ends, 1, 10))
  out <- file.path(cache_dir(source, aoi, "raw"), sprintf("items_%s.geojson", paste(tag, collapse = "_")))
  if (file.exists(out) && !refresh) {
    log("stac: cached, skipping search: ", out)
    return(out)
  }
  log("stac: searching ", api, " collection=", collection, " datetime=", datetime)
  items <- rstac::stac(api) |>
    rstac::stac_search(collections = collection, bbox = bbox, datetime = datetime, limit = limit) |>
    rstac::post_request() |>
    rstac::items_fetch()
  jsonlite::write_json(unclass(items), out, auto_unbox = TRUE, digits = NA)
  log("stac: ", length(items$features), " items saved to ", out)
  out
}

#' Pick the most recent low-cloud Sentinel-2 acquisition for an AOI from a
#' cached item collection (fetch_stac()), and save a true-colour window of it.
#'
#' Items are grouped by acquisition (satellite and date). A group qualifies if
#' one item's footprint contains the whole AOI (that item alone is used), or
#' if the footprints of its items together cover the AOI. That is a same-day
#' mosaic across adjacent MGRS tiles, needed where an AOI straddles a tile
#' edge. Groups whose worst scene cloud is above `max_scene_cloud` are
#' skipped. For each group, newest first, the SCL band is read by window over
#' the AOI (each AOI part from one item only, so no pixel is counted twice).
#' The first group with cloud or shadow (`scl_cloud_classes`) at most
#' `max_aoi_cloud_pct`, and snow (`scl_snow_classes`) at most
#' `max_aoi_snow_pct`, is used. Its TCI (visual) COGs are read by window (AOI
#' bbox plus `pad_m`), merged if more than one, and written to
#' data/extracted/<source>/<aoi>/<id>_TCI.tif. Nothing is downloaded whole.
#' @return path to the TCI window, with attributes item_id ("+"-joined for a
#'   mosaic), datetime, scene_cloud, aoi_cloud_pct, aoi_snow_pct and href; or
#'   NULL if no group qualifies
fetch_s2_tci_window <- function(aoi_sf, aoi, items_path, max_scene_cloud = 20, max_aoi_cloud_pct = 1,
                                scl_cloud_classes = c(3, 8, 9, 10), scl_snow_classes = 11,
                                max_aoi_snow_pct = 100, max_candidates = 12,
                                pad_m = 500, source = "sentinel2_l2a", log = message) {
  js <- jsonlite::read_json(items_path, simplifyVector = FALSE)
  feats <- js$features
  if (!length(feats)) return(NULL)
  geoms <- sf::st_geometry(sf::st_read(jsonlite::toJSON(list(type = "FeatureCollection", features = lapply(feats, function(f)
    list(type = "Feature", properties = list(id = f$id), geometry = f$geometry))), auto_unbox = TRUE, digits = NA),
    quiet = TRUE))
  aoi4326 <- sf::st_union(sf::st_transform(sf::st_geometry(aoi_sf), 4326))
  s2_old <- sf::sf_use_s2(FALSE); on.exit(sf::sf_use_s2(s2_old), add = TRUE)
  meta <- data.frame(
    i = seq_along(feats), id = vapply(feats, `[[`, "", "id"),
    datetime = vapply(feats, function(f) f$properties$datetime, ""),
    cloud = vapply(feats, function(f) as.numeric(f$properties$`eo:cloud_cover` %||% NA), 0),
    covers = as.logical(sf::st_contains(geoms, aoi4326, sparse = FALSE)[, 1]),
    touches = as.logical(sf::st_intersects(geoms, aoi4326, sparse = FALSE)[, 1])
  )
  meta$group <- paste(substr(meta$id, 1, 3), substr(meta$datetime, 1, 10))
  groups <- list()
  for (g in unique(meta$group[order(meta$datetime, decreasing = TRUE)])) {
    m <- meta[meta$group == g & meta$touches, ]
    if (!nrow(m) || anyNA(m$cloud)) next
    if (any(m$covers)) m <- m[m$covers, ][1, ]
    else if (!isTRUE(as.logical(sf::st_covers(sf::st_union(geoms[m$i]), aoi4326, sparse = FALSE)[1, 1]))) next
    if (max(m$cloud) > max_scene_cloud) next
    groups[[length(groups) + 1]] <- m
    if (length(groups) >= max_candidates) break
  }
  log("s2: ", nrow(meta), " items; ", sum(meta$covers), " cover the whole AOI alone; trying ", length(groups),
      " acquisition(s) (scene cloud <= ", max_scene_cloud, "%; same-day tile mosaics allowed)")
  for (m in groups) {
    ff <- feats[m$i]
    vals <- c(); done <- NULL
    for (j in seq_along(ff)) {
      part <- sf::st_intersection(aoi4326, geoms[m$i[j]])
      if (!is.null(done)) part <- sf::st_difference(part, done)
      done <- if (is.null(done)) geoms[m$i[j]] else sf::st_union(done, geoms[m$i[j]])
      if (!length(part) || all(sf::st_is_empty(part))) next
      scl <- terra::rast(paste0("/vsicurl/", ff[[j]]$assets$scl$href))
      a <- terra::vect(sf::st_transform(sf::st_as_sf(part), terra::crs(scl)))
      v <- terra::values(terra::mask(terra::crop(scl, a), a), mat = FALSE)
      vals <- c(vals, v[!is.na(v)])
    }
    pct <- 100 * mean(vals %in% scl_cloud_classes)
    snow <- 100 * mean(vals %in% scl_snow_classes)
    id <- paste(m$id, collapse = "+")
    log(sprintf("s2: %s scene cloud max %.2f%%, AOI cloud/shadow %.2f%%, AOI snow %.2f%%", id, max(m$cloud), pct, snow))
    if (pct <= max_aoi_cloud_pct && snow <= max_aoi_snow_pct) {
      tcis <- lapply(ff, function(f) terra::rast(paste0("/vsicurl/", f$assets$visual$href)))
      crs1 <- terra::crs(tcis[[1]])
      if (!all(vapply(tcis, function(r) terra::crs(r) == crs1, TRUE))) {
        stop("Sentinel-2 tiles for ", id, " are in different CRSs; mosaicking them is not supported.", call. = FALSE)
      }
      e <- terra::ext(terra::project(terra::vect(sf::st_as_sf(aoi4326)), crs1)) + pad_m
      ws <- lapply(tcis, function(r) terra::crop(r, terra::intersect(terra::ext(r), e)))
      w <- if (length(ws) == 1) ws[[1]] else do.call(terra::merge, unname(ws))
      out <- file.path(cache_dir(source, aoi, "extracted"),
                       paste0(if (length(ff) == 1) id else paste0(m$group[1] |> gsub(pattern = " ", replacement = "_"),
                                                                  "_mosaic", length(ff)), "_TCI.tif"))
      # NAflag 0 as in the source COG; terra's INT1U default (255) would turn saturated pixels into NA.
      terra::writeRaster(w, out, overwrite = TRUE, datatype = "INT1U", NAflag = 0)
      log("s2: wrote true-colour window ", paste(dim(w)[1:2], collapse = "x"), " px from ", length(ff), " item(s) -> ", out)
      return(structure(out, item_id = id, datetime = ff[[1]]$properties$datetime, scene_cloud = max(m$cloud),
                       aoi_cloud_pct = pct, aoi_snow_pct = snow,
                       href = vapply(ff, function(f) f$assets$visual$href, "")))
    }
  }
  NULL
}
