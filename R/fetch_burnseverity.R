#' Fetch MTBS, RAVG or BAER fire data from FSGeodata for an AOI.
#'
#' `dataset` names one endpoint of the "burnseverity" registry entry:
#'   mtbs_burn_area_boundary, mtbs_fire_occurrence_pt, ravg_perimeters,
#'   ravg_perimeters_by_forest, baer_assessment_boundary, baer_soil_burn_severity
#' There is deliberately no default. The products differ in what they
#' represent (perimeters, points, classified soil burn severity), so the
#' caller chooses.
#'
#' The national geodatabase is cached once at data/raw/burnseverity/national/
#' and extracted to data/extracted/burnseverity/national/. Features that
#' intersect the AOI are written, unclipped and in the source CRS, to
#' data/extracted/burnseverity/<aoi>/<dataset>.gpkg with a .meta.json. If that
#' file exists the subset step is skipped.
#'
#' @param aoi_sf sf object; its geometries are unioned to form the AOI
#' @param aoi aoi_id used for the cache directory
#' @return path to the AOI GeoPackage
fetch_burnseverity <- function(aoi_sf, aoi, dataset, refresh = FALSE, log = message) {
  reg <- registry_get("burnseverity")
  if (missing(dataset) || !dataset %in% names(reg$endpoints)) {
    stop("fetch_burnseverity(): choose `dataset` from: ",
         paste(names(reg$endpoints), collapse = ", "), call. = FALSE)
  }
  if (!inherits(aoi_sf, c("sf", "sfc"))) stop("aoi_sf must be an sf or sfc object.", call. = FALSE)

  out_path <- file.path(cache_dir("burnseverity", aoi, "extracted"), paste0(dataset, ".gpkg"))
  if (file.exists(out_path) && !refresh) {
    log("burnseverity: cached, skipping subset: ", out_path)
    return(out_path)
  }

  url <- reg$endpoints[[dataset]]
  gdb <- download_gdb_zip(url, source = "burnseverity", aoi = "national", refresh = refresh, log = log)
  layers <- sf::st_layers(gdb)$name
  if (length(layers) != 1) {
    stop("Expected one layer in ", gdb, ", found: ", paste(layers, collapse = ", "),
         ". Choose a layer explicitly before continuing.", call. = FALSE)
  }
  x <- sf::st_read(gdb, layer = layers, quiet = TRUE)
  log("burnseverity: read ", nrow(x), " features from ", layers, " (CRS ", sf::st_crs(x)$input, ")")

  aoi_geom <- sf::st_union(sf::st_transform(sf::st_geometry(aoi_sf), sf::st_crs(x)))
  sf::sf_use_s2(FALSE)
  on.exit(sf::sf_use_s2(TRUE), add = TRUE)
  invalid <- !sf::st_is_valid(x)
  if (any(invalid, na.rm = TRUE)) {
    log("burnseverity: ", sum(invalid, na.rm = TRUE), " source geometries are invalid; they are kept ",
        "unmodified and tested with GEOS planar predicates")
  }
  hit <- lengths(sf::st_intersects(x, aoi_geom)) > 0
  sub <- x[hit, ]
  log("burnseverity: ", nrow(sub), " of ", nrow(x), " features intersect AOI '", aoi, "'")

  sf::st_write(sub, out_path, layer = dataset, delete_dsn = TRUE, quiet = TRUE)

  # Tracked manifest of the cached national download (CLAUDE.md, source_snapshot).
  zip_path <- attr(gdb, "zip_path")
  zip_md5 <- unname(tools::md5sum(zip_path))
  snap_path <- file.path("data/snapshots", paste0("burnseverity_", dataset, ".json"))
  prev <- if (file.exists(snap_path)) jsonlite::read_json(snap_path) else NULL
  if (is.null(prev) || !identical(prev$md5, zip_md5)) {
    jsonlite::write_json(list(
      source = "burnseverity", endpoint = dataset, url = url, cached_file = zip_path,
      bytes = file.size(zip_path), md5 = zip_md5,
      file_mtime_utc = format(file.mtime(zip_path), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"),
      recorded_utc = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")
    ), snap_path, auto_unbox = TRUE, pretty = TRUE)
    log("burnseverity: snapshot manifest written: ", snap_path, " md5 ", zip_md5)
  }

  write_meta(
    out_path,
    input_sources = c(url, reg$metadata[[dataset]]),
    notes = paste0(
      "Features of ", layers, " that intersect the union of AOI '", aoi, "' ",
      "(planar intersects test in the source CRS, s2 off). Not clipped: features keep their full ",
      "geometry and attributes. Source CRS kept (", sf::st_crs(x)$input, "). ",
      sum(invalid, na.rm = TRUE), " source geometries were invalid and were not repaired."
    ),
    extra = list(
      dataset = dataset, aoi = aoi, n_features = nrow(sub), n_source_features = nrow(x),
      source_registry_entry = "burnseverity", source_last_checked = reg$last_checked,
      source_snapshot = snap_path, source_zip_md5 = zip_md5
    )
  )
  log("burnseverity: wrote ", out_path)
  out_path
}
