#' Fetch a Rangeland Analysis Platform (RAP) time series for an AOI.
#'
#' POSTs the AOI (sf polygon(s), dissolved, sent in EPSG:4326) to the RAP API
#' endpoint named in registry/datasets.yaml (source "rap"). Caches the raw JSON
#' response at data/raw/rap/<aoi>/<endpoint>_mask<mask>.json and skips the
#' request if it exists.
#'
#' @param endpoint one of the registry endpoint names: cover,
#'   cover_meteorology, production, production_16day
#' @param year NULL for all years, or a single year
#' @return path to the cached JSON response
fetch_rap <- function(aoi_sf, aoi, endpoint = "cover", mask = TRUE, year = NULL,
                      refresh = FALSE, log = message) {
  reg <- registry_get("rap")
  url <- reg$endpoints[[endpoint]]
  if (is.null(url)) stop("No RAP endpoint '", endpoint, "' in the registry.", call. = FALSE)

  yr_tag <- if (is.null(year)) "allyears" else as.character(year)
  out <- file.path(cache_dir("rap", aoi, "raw"),
                   sprintf("%s_mask%s_%s.json", endpoint, tolower(mask), yr_tag))
  if (file.exists(out) && !refresh) {
    log("rap: cached, skipping request: ", out)
    return(out)
  }
  geom <- sf::st_union(sf::st_transform(sf::st_geometry(aoi_sf), 4326))
  feature <- jsonlite::fromJSON(geojsonsf_like(geom), simplifyVector = FALSE)
  props <- list(mask = mask)
  if (!is.null(year)) props$year <- year
  body <- list(type = "Feature", geometry = feature, properties = props)

  log("rap: POST ", url, " aoi=", aoi, " mask=", mask, " year=", yr_tag)
  resp <- httr2::request(url) |>
    httr2::req_body_json(body, auto_unbox = TRUE, digits = NA) |>
    httr2::req_retry(max_tries = 3) |>
    httr2::req_timeout(600) |>
    httr2::req_perform()
  writeLines(httr2::resp_body_string(resp), out)
  log("rap: saved ", out)
  out
}

# GeoJSON geometry string for an sfc of length 1, via a temporary GeoJSON file
# (sf/GDAL), so no extra dependency is needed.
geojsonsf_like <- function(geom) {
  tmp <- tempfile(fileext = ".geojson")
  on.exit(unlink(tmp))
  sf::st_write(sf::st_sf(geometry = geom), tmp, driver = "GeoJSON", quiet = TRUE)
  fc <- jsonlite::fromJSON(tmp, simplifyVector = FALSE)
  jsonlite::toJSON(fc$features[[1]]$geometry, auto_unbox = TRUE, digits = NA)
}
