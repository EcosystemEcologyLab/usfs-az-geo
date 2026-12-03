#' Fetch USGS 3DEP lidar (LAZ tiles) for an AOI, for use with lidR.
#'
#' NOT IMPLEMENTED: blocked by two open decisions recorded in
#' registry/datasets.yaml (source "lidar_3dep") and CLAUDE.md:
#'   1. PI decision 2026-12-03: no point clouds until an external drive is
#'      added (config/project.yaml allow_point_clouds: false).
#'   2. The registered AWS source has EPT (unreadable by lidR without PDAL)
#'      and Requester Pays raw LAZ. A free, unsigned LAZ-tile source has not
#'      been registered.
#' Caching, once implemented: data/raw/lidar_3dep/<aoi>/.
fetch_lidar <- function(aoi_sf, aoi, refresh = FALSE, log = message) {
  cfg <- read_project_config()
  if (!isTRUE(cfg$allow_point_clouds)) {
    stop("fetch_lidar(): point clouds are disabled (config/project.yaml allow_point_clouds: false) ",
         "until an external drive is added. PI decision 2026-12-03.", call. = FALSE)
  }
  reg <- registry_get("lidar_3dep")
  stop("fetch_lidar(): no LAZ-tile access method is registered that lidR can read without PDAL ",
       "or Requester Pays credentials. See registry notes: ", reg$notes, call. = FALSE)
}
