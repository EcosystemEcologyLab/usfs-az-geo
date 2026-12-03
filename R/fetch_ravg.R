#' Read a window of a RAVG national thematic mosaic for an AOI and save it.
#'
#' The file name is taken from the gateway page (registry
#' ravg_rasters$endpoints$gateway_dir), because the names are irregular (for
#' example ravg_2025_cbi4_20260126.tif). Only the AOI window, plus `pad_m`, is
#' read over HTTP byte ranges (GDAL /vsicurl/). Output:
#' data/extracted/ravg_rasters/<aoi>/<file>, in the mosaic's CRS (EPSG:5070).
#' @return path to the window GeoTIFF, with attribute "url"
fetch_ravg_window <- function(aoi_sf, aoi, year, product = "cbi4", pad_m = 500,
                              refresh = FALSE, log = message) {
  reg <- registry_get("ravg_rasters")
  gw <- reg$endpoints$gateway_dir
  page <- httr2::resp_body_string(httr2::req_perform(httr2::req_timeout(httr2::request(gw), 120)))
  files <- unique(regmatches(page, gregexpr("ravg_[0-9]{4}_[a-z0-9]+(_[0-9]{8})?\\.tif", page))[[1]])
  f <- files[grepl(sprintf("^ravg_%d_%s(_[0-9]{8})?\\.tif$", as.integer(year), product), files)]
  if (length(f) != 1) {
    stop("RAVG gateway lists ", length(f), " files for ", year, " ", product, ": ",
         paste(f, collapse = ", "), call. = FALSE)
  }
  url <- paste0(gw, f)
  out <- file.path(cache_dir("ravg_rasters", aoi, "extracted"), f)
  if (file.exists(out) && !refresh) {
    log("ravg_rasters: cached window, skipping read: ", out)
    return(structure(out, url = url))
  }
  r <- terra::rast(paste0("/vsicurl/", url))
  a <- sf::st_transform(sf::st_geometry(aoi_sf), terra::crs(r))
  e <- terra::ext(as.numeric(sf::st_bbox(a))[c(1, 3, 2, 4)]) + pad_m
  w <- terra::crop(r, e)
  terra::writeRaster(w, out, overwrite = TRUE, datatype = "INT1U")
  log("ravg_rasters: read window ", paste(dim(w)[1:2], collapse = "x"), " px of ", f, " -> ", out)
  structure(out, url = url)
}
