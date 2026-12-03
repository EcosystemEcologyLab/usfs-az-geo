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
