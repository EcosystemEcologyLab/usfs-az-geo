#' Query one layer of an ArcGIS REST MapServer named in the registry and cache
#' the result as GeoJSON (EPSG:4326).
#'
#' The service URL comes from registry/datasets.yaml: `source` names the entry
#' and `service_key` names the endpoint inside it. The result is cached at
#' data/raw/<source>/<aoi>/<name>.geojson and the query is skipped if that
#' file exists. Results are paged with resultOffset, and the function stops if
#' the server reports a transfer limit that paging did not clear.
#'
#' @param where SQL where clause (default "1=1")
#' @param bbox optional numeric c(xmin, ymin, xmax, ymax) in EPSG:4326
#' @param fields outFields (default "*")
#' @return path to the cached GeoJSON
fetch_arcgis_layer <- function(source, service_key, layer, aoi, name, where = "1=1",
                               bbox = NULL, fields = "*", refresh = FALSE, log = message) {
  reg <- registry_get(source)
  base <- reg$endpoints[[service_key]]
  if (is.null(base)) stop("No endpoint '", service_key, "' for ", source, " in the registry.", call. = FALSE)
  out_path <- file.path(cache_dir(source, aoi, "raw"), paste0(name, ".geojson"))
  if (file.exists(out_path) && !refresh) {
    log(source, ": cached, skipping query: ", out_path)
    return(out_path)
  }
  url <- paste0(base, "/", layer, "/query")
  params <- list(where = where, outFields = fields, outSR = 4326, f = "geojson",
                 returnGeometry = "true")
  if (!is.null(bbox)) {
    params <- c(params, list(geometry = paste(bbox, collapse = ","), geometryType = "esriGeometryEnvelope",
                             inSR = 4326, spatialRel = "esriSpatialRelIntersects"))
  }
  pages <- list()
  offset <- 0
  repeat {
    resp <- httr2::request(url) |>
      httr2::req_url_query(!!!c(params, list(resultOffset = offset))) |>
      httr2::req_retry(max_tries = 3) |>
      httr2::req_timeout(180) |>
      httr2::req_perform()
    body <- httr2::resp_body_string(resp)
    js <- jsonlite::fromJSON(body, simplifyVector = FALSE)
    if (!is.null(js$error)) {
      stop(source, " query failed (", url, ", where: ", where, "): ", js$error$message, call. = FALSE)
    }
    n <- length(js$features)
    if (n > 0) pages[[length(pages) + 1]] <- sf::st_read(body, quiet = TRUE)
    more <- isTRUE(js$exceededTransferLimit) || isTRUE(js$properties$exceededTransferLimit)
    if (!more || n == 0) break
    offset <- offset + n
  }
  x <- if (length(pages)) do.call(rbind, pages) else sf::st_sf(geometry = sf::st_sfc(crs = 4326))
  sf::st_write(x, out_path, driver = "GeoJSON", delete_dsn = TRUE, quiet = TRUE)
  log(source, ": ", nrow(x), " features from ", url, " (where: ", where, ") -> ", out_path)
  out_path
}
