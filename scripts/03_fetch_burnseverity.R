# 03_fetch_burnseverity.R
# Fetch the six MTBS, RAVG and BAER datasets listed under "burnseverity" in
# registry/datasets.yaml from FSGeodata, and write the features that intersect
# the six Arizona forests to data/extracted/burnseverity/arizona_forests/,
# each with a .meta.json. Features are not clipped or reprojected.
#
# Needs the output of 01. Run from the project root:
#   Rscript scripts/03_fetch_burnseverity.R

source("R/pipeline_config.R")
for (f in list.files("R", pattern = "^fetch_.*\\.R$", full.names = TRUE)) source(f)
log <- start_run_log("03_fetch_burnseverity")

tryCatch({
  check_pipeline_config()
  forests_path <- "data/processed/fsgeodata/arizona_forests/az_national_forests_epsg26912.gpkg"
  if (!file.exists(forests_path)) {
    stop("Required input missing: ", forests_path, ". Run scripts/01_fetch_forest_boundaries.R first.")
  }
  forests <- sf::st_read(forests_path, quiet = TRUE)
  log("AOI arizona_forests: ", nrow(forests), " forests from ", forests_path)

  datasets <- names(registry_get("burnseverity")$endpoints)
  n_total <- 0
  for (ds in datasets) {
    out <- fetch_burnseverity(forests, aoi = "arizona_forests", dataset = ds, log = log)
    n <- nrow(sf::st_read(out, quiet = TRUE))
    n_total <- n_total + n
    log(sprintf("%-26s %6d features -> %s", ds, n, out))
  }
  log("SUCCESS")
  message(sprintf("Script 03 complete: %d records processed, 0 excluded, 0 unknown", n_total))
}, error = function(e) {
  log("FAILURE: ", conditionMessage(e))
  quit(status = 1)
})
