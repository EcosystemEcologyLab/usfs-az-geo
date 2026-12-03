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

#' Pick the most recent low-cloud Sentinel-2 scene for an AOI from a cached
#' item collection (fetch_stac()), and save a true-colour window of it.
#'
#' Candidates are items whose footprint contains the whole AOI and whose scene
#' cloud cover is at most `max_scene_cloud`, newest first. For each candidate
#' the SCL band is read by window, and the share of AOI pixels in
#' `scl_cloud_classes` is computed. The first candidate at or below
#' `max_aoi_cloud_pct`, with snow (`scl_snow_classes`) at most `max_aoi_snow_pct`, is used: its TCI (visual) COG is read by window (AOI
#' bbox plus `pad_m`) and written to
#' data/extracted/<source>/<aoi>/<item_id>_TCI.tif. Nothing is downloaded whole.
#' @return path to the TCI window, with attributes item_id, datetime,
#'   scene_cloud, aoi_cloud_pct and href; or NULL if no candidate qualifies
fetch_s2_tci_window <- function(aoi_sf, aoi, items_path, max_scene_cloud = 20, max_aoi_cloud_pct = 1,
                                scl_cloud_classes = c(3, 8, 9, 10), scl_snow_classes = 11,
                                max_aoi_snow_pct = 100, max_candidates = 12,
                                pad_m = 500, source = "sentinel2_l2a", log = message) {
  js <- jsonlite::read_json(items_path, simplifyVector = FALSE)
  feats <- js$features
  if (!length(feats)) return(NULL)
  geoms <- sf::st_read(jsonlite::toJSON(list(type = "FeatureCollection", features = lapply(feats, function(f)
    list(type = "Feature", properties = list(id = f$id), geometry = f$geometry))), auto_unbox = TRUE, digits = NA),
    quiet = TRUE)
  aoi4326 <- sf::st_union(sf::st_transform(sf::st_geometry(aoi_sf), 4326))
  s2_old <- sf::sf_use_s2(FALSE); on.exit(sf::sf_use_s2(s2_old), add = TRUE)
  covers <- as.logical(sf::st_contains(geoms, aoi4326, sparse = FALSE)[, 1])
  meta <- data.frame(
    i = seq_along(feats), id = vapply(feats, `[[`, "", "id"),
    datetime = vapply(feats, function(f) f$properties$datetime, ""),
    cloud = vapply(feats, function(f) as.numeric(f$properties$`eo:cloud_cover` %||% NA), 0),
    covers = covers
  )
  cand <- meta[meta$covers & !is.na(meta$cloud) & meta$cloud <= max_scene_cloud, ]
  cand <- utils::head(cand[order(cand$datetime, decreasing = TRUE), ], max_candidates)
  log("s2: ", nrow(meta), " items; ", sum(meta$covers), " cover the whole AOI; trying ", nrow(cand),
      " (scene cloud <= ", max_scene_cloud, "%)")
  for (k in seq_len(nrow(cand))) {
    f <- feats[[cand$i[k]]]
    scl <- terra::rast(paste0("/vsicurl/", f$assets$scl$href))
    a <- terra::vect(sf::st_transform(sf::st_as_sf(aoi4326), terra::crs(scl)))
    v <- terra::values(terra::mask(terra::crop(scl, a), a), mat = FALSE)
    v <- v[!is.na(v)]
    pct <- 100 * mean(v %in% scl_cloud_classes)
    snow <- 100 * mean(v %in% scl_snow_classes)
    log(sprintf("s2: %s scene cloud %.2f%%, AOI cloud/shadow %.2f%%, AOI snow %.2f%%", f$id, cand$cloud[k], pct, snow))
    if (pct <= max_aoi_cloud_pct && snow <= max_aoi_snow_pct) {
      tci <- terra::rast(paste0("/vsicurl/", f$assets$visual$href))
      e <- terra::ext(terra::project(a, terra::crs(tci))) + pad_m
      w <- terra::crop(tci, e)
      out <- file.path(cache_dir(source, aoi, "extracted"), paste0(f$id, "_TCI.tif"))
      terra::writeRaster(w, out, overwrite = TRUE, datatype = "INT1U")
      log("s2: wrote true-colour window ", paste(dim(w)[1:2], collapse = "x"), " px -> ", out)
      return(structure(out, item_id = f$id, datetime = f$properties$datetime, scene_cloud = cand$cloud[k],
                       aoi_cloud_pct = pct, aoi_snow_pct = snow, href = f$assets$visual$href))
    }
  }
  NULL
}
