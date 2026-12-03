# 01_fetch_forest_boundaries.R
# Fetch national forest administrative boundaries from FSGeodata, select the
# six Arizona forests listed in config/forests.yaml, reproject to the analysis
# CRS (config/project.yaml) and save to data/processed with a .meta.json.
#
# Run from the project root:  Rscript scripts/01_fetch_forest_boundaries.R

source("R/pipeline_config.R")
for (f in list.files("R", pattern = "^fetch_.*\\.R$", full.names = TRUE)) source(f)
log <- start_run_log("01_fetch_forest_boundaries")

tryCatch({
  check_pipeline_config()
  for (req in c("registry/datasets.yaml", "config/project.yaml", "config/forests.yaml")) {
    if (!file.exists(req)) stop("Required input missing: ", req)
  }
  cfg <- read_project_config()
  fcfg <- yaml::read_yaml("config/forests.yaml")
  if (length(fcfg$forests) != 6) stop("config/forests.yaml lists ", length(fcfg$forests), " forests, expected 6.")

  gdb <- fetch_fsgeodata("admin_forest_gdb", aoi = "national", log = log)

  # Snapshot manifest of the cached source (tracked in git; small, human-readable).
  zip_path <- file.path(cache_dir("fsgeodata", "national", "raw"), basename(attr(gdb, "url")))
  snap_path <- file.path("data/snapshots", "fsgeodata_admin_forest.json")
  snap <- list(
    source = "fsgeodata", endpoint = "admin_forest_gdb", url = attr(gdb, "url"),
    cached_file = zip_path, bytes = file.size(zip_path),
    md5 = unname(tools::md5sum(zip_path)),
    file_mtime_utc = format(file.mtime(zip_path), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"),
    recorded_utc = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")
  )
  prev <- if (file.exists(snap_path)) jsonlite::read_json(snap_path) else NULL
  if (is.null(prev) || !identical(prev$md5, snap$md5)) {
    jsonlite::write_json(snap, snap_path, auto_unbox = TRUE, pretty = TRUE)
    log("snapshot manifest written: ", snap_path, " md5 ", snap$md5)
  } else log("snapshot manifest unchanged (md5 ", snap$md5, ")")
  layer <- sf::st_layers(gdb)$name
  if (length(layer) != 1) stop("Expected one layer in ", gdb, ", found: ", paste(layer, collapse = ", "))
  all_forests <- sf::st_read(gdb, layer = layer, quiet = TRUE)
  log("read ", nrow(all_forests), " features from ", basename(gdb), " (CRS ", sf::st_crs(all_forests)$input, ")")

  # Select by the configured key and check each match against the config.
  key <- fcfg$match_field
  codes <- vapply(fcfg$forests, `[[`, "", "forestorgcode")
  sel <- all_forests[all_forests[[key]] %in% codes, ]
  for (fr in fcfg$forests) {
    hit <- sel[sel[[key]] == fr$forestorgcode, ]
    if (nrow(hit) != 1) stop(key, " ", fr$forestorgcode, " matched ", nrow(hit), " features, expected 1.")
    if (hit$FORESTNAME != fr$forestname || hit$ADMINFORESTID != fr$adminforestid) {
      stop("Source data for ", fr$forestorgcode, " no longer matches config/forests.yaml: got '",
           hit$FORESTNAME, "' ", hit$ADMINFORESTID, ". Re-check the source before continuing.")
    }
  }
  sel$short_name <- vapply(fcfg$forests, `[[`, "", "short_name")[match(sel[[key]], codes)]
  log("selected ", nrow(sel), " forests: ", paste(sel$FORESTNAME, collapse = "; "))

  n_invalid <- sum(!sf::st_is_valid(sel))
  if (n_invalid > 0) stop(n_invalid, " selected geometries are invalid; not repairing silently. Inspect before proceeding.")
  log("geometry validity: all ", nrow(sel), " valid")

  out_sf <- sf::st_transform(sel, cfg$analysis_crs)
  # Sanity check (logged, not used to alter data): computed area vs GIS_ACRES.
  acres <- as.numeric(sf::st_area(out_sf)) / 4046.8564224
  log("area check, computed acres / GIS_ACRES: ",
      paste(sprintf("%s %.4f", out_sf$short_name, acres / out_sf$GIS_ACRES), collapse = ", "))

  out_dir <- cache_dir("fsgeodata", "arizona_forests", "processed")
  out_path <- file.path(out_dir, "az_national_forests_epsg26912.gpkg")
  sf::st_write(out_sf, out_path, layer = "az_national_forests", delete_dsn = TRUE, quiet = TRUE)
  log("wrote ", out_path)

  reg <- registry_get("fsgeodata")
  meta_path <- write_meta(
    out_path,
    input_sources = c(attr(gdb, "url"), "config/forests.yaml"),
    notes = paste0(
      "Administrative forest boundaries, selected by ", key, " (",
      paste(codes, collapse = ", "), "). Reprojected from ", sf::st_crs(all_forests)$input,
      " to ", cfg$analysis_crs, " with sf::st_transform (default PROJ pipeline). ",
      "Not clipped to the Arizona state boundary. Geometries unmodified otherwise."
    ),
    extra = list(
      crs = cfg$analysis_crs,
      n_features = nrow(out_sf),
      source_registry_entry = "fsgeodata",
      source_last_checked = reg$last_checked,
      source_snapshot = snap_path
    )
  )
  log("wrote ", meta_path)
  log("SUCCESS")
  message(sprintf("Script 01 complete: %d records processed, 0 excluded, 0 unknown", nrow(out_sf)))
}, error = function(e) {
  log("FAILURE: ", conditionMessage(e))
  quit(status = 1)
})
