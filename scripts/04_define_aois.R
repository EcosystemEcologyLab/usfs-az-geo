# 04_define_aois.R
# Build the provisional focus-site AOIs from config/aois/aoi_definitions.yaml
# and write each one to config/aois/<aoi_id>.geojson (EPSG:4326) with a
# .meta.json. An AOI whose status is "unresolved" is not built. For Cave Creek,
# the candidate streams and their HUC12s are written to
# outputs/aois/cave_creek_candidates.csv for the PI to choose from.
#
# Needs the output of 01. Run from the project root:
#   Rscript scripts/04_define_aois.R

source("R/pipeline_config.R")
for (f in list.files("R", pattern = "^fetch_.*\\.R$", full.names = TRUE)) source(f)
log <- start_run_log("04_define_aois")

tryCatch({
  check_pipeline_config()
  def_path <- "config/aois/aoi_definitions.yaml"
  forests_path <- "data/processed/fsgeodata/arizona_forests/az_national_forests_epsg26912.gpkg"
  for (req in c(def_path, forests_path)) if (!file.exists(req)) stop("Required input missing: ", req)
  cfg <- read_project_config()
  defs <- yaml::read_yaml(def_path)
  forests <- sf::st_read(forests_path, quiet = TRUE)
  utm <- sf::st_crs(cfg$analysis_crs)
  now <- format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")
  sql_in <- function(ids) paste0("('", paste(ids, collapse = "','"), "')")

  # Recreation sites: the national file (9 MB). REST queries on the EDW
  # recreation-site MapServer fail with HTTP 400 for some areas (step 2 log).
  rec_reg <- registry_get("fsgeodata_recreation")
  rec_gdb <- download_gdb_zip(rec_reg$endpoints$recsite_gdb, source = "fsgeodata_recreation",
                              aoi = "national", log = log)
  recsites <- sf::st_read(rec_gdb, quiet = TRUE)
  names(recsites) <- tolower(names(recsites))
  sf::st_geometry(recsites) <- "shape"

  write_aoi <- function(id, geom_utm, d, registry_entry, source_layer, feature_ids, input_sources) {
    g <- sf::st_union(sf::st_make_valid(geom_utm))
    x <- sf::st_sf(
      aoi_id = id, status = d$status, method = d$method,
      source_registry_entry = registry_entry, source_layer = source_layer,
      feature_ids = paste(feature_ids, collapse = ";"),
      provenance = gsub("\\s+", " ", d$review), created_utc = now,
      geometry = sf::st_transform(g, 4326)
    )
    out <- file.path("config/aois", paste0(id, ".geojson"))
    sf::st_write(x, out, driver = "GeoJSON", delete_dsn = TRUE, quiet = TRUE,
                 layer_options = "RFC7946=YES")
    area_km2 <- as.numeric(sf::st_area(g)) / 1e6
    write_meta(out, input_sources = c(input_sources, def_path),
               notes = paste0("AOI status: ", d$status, ". Method: ", d$method, ". ",
                              gsub("\\s+", " ", d$review)),
               extra = list(crs = "EPSG:4326", aoi_id = id, status = d$status,
                            area_km2_epsg26912 = round(area_km2, 3),
                            source_registry_entry = registry_entry,
                            source_layer = source_layer, feature_ids = feature_ids))
    log(sprintf("wrote %s (%s, %.2f km2, features: %s)", out, d$method, area_km2,
                paste(feature_ids, collapse = ",")))
  }

  n_built <- 0
  unresolved <- character(0)
  for (id in names(defs$aois)) {
    d <- defs$aois[[id]]
    if (identical(d$status, "unresolved")) {
      log(id, ": unresolved, not built. ", gsub("\\s+", " ", d$review))
      unresolved <- c(unresolved, id)
      next
    }
    if (d$method == "wbd_huc12") {
      p <- fetch_arcgis_layer("wbd", "mapserver", registry_get("wbd")$endpoints$huc12_layer,
                              aoi = id, name = paste0("wbd_huc12_", paste(sort(d$huc12), collapse = "_")),
                              where = paste0("huc12 IN ", sql_in(d$huc12)),
                              fields = "huc12,name,areasqkm,loaddate", log = log)
      h <- sf::st_read(p, quiet = TRUE)
      if (!setequal(h$huc12, d$huc12)) {
        stop(id, ": expected HUC12 ", paste(d$huc12, collapse = ","), ", got ", paste(h$huc12, collapse = ","))
      }
      log(id, ": HUC12 ", paste(sprintf("%s '%s' %.2f km2", h$huc12, h$name, h$areasqkm), collapse = "; "))
      write_aoi(id, sf::st_transform(h, utm), d, "wbd", "wbd MapServer layer 6 (12-digit HU)",
                paste0(h$huc12, " ", h$name), registry_get("wbd")$endpoints$mapserver)
    } else if (d$method == "recsite_buffer") {
      # Select by site_cn (unique); site_id is not unique nationally.
      s <- recsites[recsites$site_cn %in% d$site_cn, ]
      if (nrow(s) != length(d$site_cn) || !setequal(s$site_cn, d$site_cn)) {
        stop(id, ": expected one record per site_cn ", paste(d$site_cn, collapse = ","), ", got ", nrow(s))
      }
      if (!setequal(s$site_id, d$site_ids)) {
        stop(id, ": site_cn and site_ids in ", def_path, " disagree: got site_id ", paste(s$site_id, collapse = ","))
      }
      allowed <- c(defs$recsite_types, d$extra_types)
      bad <- s$site_type[!s$site_type %in% allowed]
      if (length(bad)) stop(id, ": site types not allowed (recsite_types + extra_types): ", paste(bad, collapse = ","))
      su <- sf::st_transform(s, utm)
      dmax <- max(as.numeric(sf::st_distance(su)))
      log(id, ": sites ", paste(sprintf("%s %s (%s)", s$site_id, s$site_name, s$site_type), collapse = "; "),
          sprintf("; max distance between sites %.0f m", dmax))
      write_aoi(id, sf::st_buffer(sf::st_geometry(su), defs$recsite_buffer_m), d, "fsgeodata_recreation",
                paste0("Rec_Infra_RecSite (FSGeodata), ", defs$recsite_buffer_m, " m buffer, dissolved"),
                paste0(s$site_id, " (site_cn ", s$site_cn, ") ", s$site_name, " (", s$site_type, ")"),
                rec_reg$endpoints$recsite_gdb)
    } else if (d$method == "wilderness") {
      p <- fetch_arcgis_layer("fsgeodata_wilderness", "wilderness_mapserver", 0, aoi = id,
                              name = "wilderness", where = paste0("wildernessid = '", d$wildernessid, "'"),
                              fields = "wildernessid,wildernessname,wid,gis_acres,boundarystatus", log = log)
      w <- sf::st_read(p, quiet = TRUE)
      if (nrow(w) != 1) stop(id, ": expected 1 wilderness feature for ", d$wildernessid, ", got ", nrow(w))
      log(id, ": ", w$wildernessname, ", GIS_ACRES ", w$gis_acres, ", BOUNDARYSTATUS '", w$boundarystatus, "'")
      write_aoi(id, sf::st_transform(w, utm), d, "fsgeodata_wilderness",
                "EDW_Wilderness_02 MapServer layer 0 (National Wilderness Areas)",
                paste0(w$wildernessid, " ", w$wildernessname),
                registry_get("fsgeodata_wilderness")$endpoints$wilderness_mapserver)
    } else {
      stop(id, ": unknown method '", d$method, "'")
    }
    n_built <- n_built + 1
  }

  # Candidates for unresolved creek AOIs: every NHDPlus HR flowline with the
  # name in Arizona, grouped by GNIS ID, with the forest(s) and HUC12s it
  # touches and the creek length inside each HUC12.
  az_bbox <- c(-114.9, 31.3, -109.0, 37.0)  # Arizona, rounded outward
  sf::sf_use_s2(FALSE)
  for (id in intersect(unresolved, "cave_creek")) {
    nm <- defs$aois[[id]]$search$nhd_gnis_name
    nreg <- registry_get("nhdplus_hr")
    p <- fetch_arcgis_layer("nhdplus_hr", "nhdplus_hr_mapserver", nreg$endpoints$network_flowline_layer,
                            aoi = id, name = "nhd_flowlines", where = paste0("gnis_name = '", nm, "'"),
                            bbox = az_bbox, fields = "gnis_name,gnis_id,lengthkm,vpuid,reachcode", log = log)
    fl <- sf::st_transform(sf::st_read(p, quiet = TRUE), utm)
    rows <- list()
    for (g in sort(unique(fl$gnis_id))) {
      s <- sf::st_union(fl[fl$gnis_id == g, ])
      fo <- forests$short_name[lengths(sf::st_intersects(forests, s)) > 0]
      bb <- sf::st_bbox(sf::st_transform(s, 4326))
      hp <- fetch_arcgis_layer("wbd", "mapserver", 6, aoi = id, name = paste0("wbd_huc12_gnis", g),
                               bbox = round(as.numeric(bb), 4), fields = "huc12,name,areasqkm", log = log)
      h <- sf::st_transform(sf::st_read(hp, quiet = TRUE), utm)
      h <- h[lengths(sf::st_intersects(h, s)) > 0, ]
      km <- vapply(seq_len(nrow(h)), function(i) as.numeric(sum(sf::st_length(sf::st_intersection(s, h[i, ])))) / 1000, 0)
      h <- h[km >= 0.1, ]; km <- km[km >= 0.1]  # drop boundary slivers under 100 m
      cen <- sf::st_coordinates(sf::st_transform(sf::st_centroid(s), 4326))
      rows[[g]] <- data.frame(
        gnis_id = g, creek_km = round(as.numeric(sf::st_length(s)) / 1000, 1),
        forest = if (length(fo)) paste(fo, collapse = ";") else "none",
        centroid_lon = round(cen[1], 4), centroid_lat = round(cen[2], 4),
        huc12 = paste(h$huc12, collapse = ";"), huc12_name = paste(h$name, collapse = ";"),
        huc12_creek_km = paste(round(km, 1), collapse = ";"))
    }
    cand <- do.call(rbind, rows)
    cand <- cand[order(cand$forest == "none", cand$gnis_id), ]
    dir.create("outputs/aois", recursive = TRUE, showWarnings = FALSE)
    out <- file.path("outputs/aois", paste0(id, "_candidates.csv"))
    utils::write.csv(cand, out, row.names = FALSE)
    write_meta(out, input_sources = c(nreg$endpoints$nhdplus_hr_mapserver, registry_get("wbd")$endpoints$mapserver),
               notes = paste0("Candidates for unresolved AOI '", id, "': NHDPlus HR network flowlines named '", nm,
                              "' within the Arizona bbox, grouped by GNIS ID. HUC12s that the creek crosses for at least 100 m."),
               extra = list(n_candidates = nrow(cand), source_registry_entry = "nhdplus_hr"))
    log(id, ": ", nrow(cand), " candidates -> ", out)
    for (i in seq_len(nrow(cand))) log("  ", paste(names(cand), cand[i, ], sep = "=", collapse = " | "))
  }

  log("SUCCESS")
  message(sprintf("Script 04 complete: %d records processed, 0 excluded, %d unknown",
                  n_built, length(unresolved)))
}, error = function(e) {
  log("FAILURE: ", conditionMessage(e))
  quit(status = 1)
})
