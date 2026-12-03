#' Fetch burn severity products (MTBS, RAVG, BAER) for an AOI.
#'
#' NOT IMPLEMENTED: the registered portal (https://burnseverity.cr.usgs.gov)
#' queues each download request and emails a link. It has no unauthenticated
#' programmatic API. Candidate services linked from the portal (EDW ArcGIS
#' REST MapServers, FSGeodata MTBS, RAVG and BAER geodatabases) are listed in
#' registry/datasets.yaml under burnseverity$notes, pending a PI decision.
#' Caching, once implemented: data/raw/burnseverity/<aoi>/.
fetch_burnseverity <- function(aoi_sf, aoi, product = c("MTBS", "RAVG", "BAER"),
                               refresh = FALSE, log = message) {
  product <- match.arg(product)
  reg <- registry_get("burnseverity")
  stop("fetch_burnseverity(): no programmatic access method has been chosen for ", product,
       ". Registry access_method: ", reg$access_method, call. = FALSE)
}
