#' Fetch USGS 3DEP lidar (LAZ tiles) for an AOI, for use with lidR.
#'
#' NOT IMPLEMENTED. PI decision 2026-12-03: no point clouds until an external
#' drive is added (config/project.yaml allow_point_clouds: false).
#' Planned endpoint: the TNM Access products API (registry/datasets.yaml,
#' lidar_3dep$endpoints$tnm_products_api), which lists plain LAZ tiles over
#' HTTPS without credentials. Before downloading, total the listed
#' sizeInBytes and check it against free space.
#' Caching, once implemented: data/raw/lidar_3dep/<aoi>/.
fetch_lidar <- function(aoi_sf, aoi, refresh = FALSE, log = message) {
  cfg <- read_project_config()
  if (!isTRUE(cfg$allow_point_clouds)) {
    stop("fetch_lidar(): point clouds are disabled (config/project.yaml allow_point_clouds: false) ",
         "until an external drive is added. PI decision 2026-12-03.", call. = FALSE)
  }
  reg <- registry_get("lidar_3dep")
  stop("fetch_lidar(): not implemented yet. Planned endpoint: ", reg$endpoints$tnm_products_api,
       " (see registry lidar_3dep notes).", call. = FALSE)
}
