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

#' List USGS 3DEP lidar point cloud tiles over an AOI from the TNM Access
#' products API. LISTING ONLY: nothing is downloaded, so this is allowed while
#' allow_point_clouds is false. The raw JSON items, all pages combined, are
#' cached at data/raw/lidar_3dep/<aoi>/tnm_lpc_listing.json.
#' @return path to the cached listing
fetch_lidar_listing <- function(aoi_sf, aoi, page_size = 200, refresh = FALSE, log = message) {
  reg <- registry_get("lidar_3dep")
  out <- file.path(cache_dir("lidar_3dep", aoi, "raw"), "tnm_lpc_listing.json")
  if (file.exists(out) && !refresh) {
    log("lidar_3dep: cached, skipping listing: ", out)
    return(out)
  }
  bb <- round(as.numeric(sf::st_bbox(sf::st_transform(aoi_sf, 4326))), 5)
  items <- list(); offset <- 0; total <- NA
  repeat {
    resp <- httr2::request(reg$endpoints$tnm_products_api) |>
      httr2::req_url_query(datasets = reg$endpoints$tnm_dataset_tag, bbox = paste(bb, collapse = ","),
                           max = page_size, offset = offset, outputFormat = "JSON") |>
      httr2::req_retry(max_tries = 3) |>
      httr2::req_timeout(180) |>
      httr2::req_perform()
    js <- httr2::resp_body_json(resp)
    if (length(js$errors)) stop("TNM products API error: ", paste(unlist(js$errors), collapse = "; "), call. = FALSE)
    total <- js$total
    items <- c(items, js$items)
    offset <- offset + length(js$items)
    if (length(js$items) == 0 || offset >= total) break
  }
  if (length(items) != total) stop("TNM listing returned ", length(items), " items, expected ", total, call. = FALSE)
  jsonlite::write_json(list(query_bbox = bb, total = total, items = items), out,
                       auto_unbox = TRUE, digits = NA, null = "null")
  log("lidar_3dep: listed ", total, " LPC tiles over bbox ", paste(bb, collapse = ","), " -> ", out)
  out
}
