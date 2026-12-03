#' Fetch a dataset from the FSGeodata Clearinghouse.
#'
#' Downloads the zipped file geodatabase named by `endpoint` in
#' registry/datasets.yaml (source "fsgeodata") to data/raw/fsgeodata/<aoi>/,
#' and unzips it to data/extracted/fsgeodata/<aoi>/. Skips the download if the
#' zip is already cached, unless refresh = TRUE.
#'
#' @return path to the extracted .gdb directory, with attributes `url` and
#'   `downloaded` (TRUE if fetched this call).
fetch_fsgeodata <- function(endpoint = "admin_forest_gdb", aoi = "national",
                            refresh = FALSE, log = message) {
  reg <- registry_get("fsgeodata")
  url <- reg$endpoints[[endpoint]]
  if (is.null(url)) stop("No endpoint '", endpoint, "' for fsgeodata in the registry.", call. = FALSE)
  download_gdb_zip(url, source = "fsgeodata", aoi = aoi, refresh = refresh, log = log)
}

#' Download a zipped file geodatabase to data/raw/<source>/<aoi>/ (skipped if
#' cached) and unzip it to data/extracted/<source>/<aoi>/. Shared by the
#' FSGeodata-hosted sources.
download_gdb_zip <- function(url, source, aoi = "national", refresh = FALSE, log = message) {
  zip_path <- file.path(cache_dir(source, aoi, "raw"), basename(url))
  downloaded <- FALSE
  if (file.exists(zip_path) && !refresh) {
    log(source, ": cached, skipping download: ", zip_path)
  } else {
    log(source, ": downloading ", url)
    tmp <- paste0(zip_path, ".part")
    httr2::request(url) |>
      httr2::req_retry(max_tries = 3) |>
      httr2::req_timeout(1800) |>
      httr2::req_perform(path = tmp)
    file.rename(tmp, zip_path)
    downloaded <- TRUE
    log(source, ": saved ", zip_path, " (", file.size(zip_path), " bytes)")
  }

  ex_dir <- cache_dir(source, aoi, "extracted")
  gdb_name <- sub("\\.zip$", "", basename(url))
  gdb_path <- file.path(ex_dir, gdb_name)
  if (downloaded || !dir.exists(gdb_path)) {
    utils::unzip(zip_path, exdir = ex_dir)
    if (!dir.exists(gdb_path)) {
      found <- list.files(ex_dir, pattern = "\\.gdb$", full.names = TRUE, include.dirs = TRUE)
      stop("Unzipped ", zip_path, " but did not find ", gdb_name, ". Found: ",
           paste(basename(found), collapse = ", "), call. = FALSE)
    }
    log(source, ": extracted to ", gdb_path)
  }
  structure(gdb_path, url = url, zip_path = zip_path, downloaded = downloaded)
}
