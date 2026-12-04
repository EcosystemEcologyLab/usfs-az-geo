# 10_site_dossier.R
# One-page site dossier for one approved AOI: a PNG panel (location, imagery,
# burn severity, RAP cover) plus a markdown page with the tables (fires,
# lidar availability, data gaps), each with a .meta.json.
# Quarto is not installed on this machine, so the prompt's fallback (PNG plus
# markdown) is used.
#
# Run from the project root, once per AOI:
#   Rscript scripts/10_site_dossier.R <aoi_id>
# Needs the outputs of 01, 03 and 04. Settings: config/dossier.yaml.
# Data footprint: AOI subsets, windowed raster reads and listings only.

args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 1) stop("Usage: Rscript scripts/10_site_dossier.R <aoi_id>")
aoi_id <- args[[1]]

source("R/pipeline_config.R")
for (f in list.files("R", pattern = "^fetch_.*\\.R$", full.names = TRUE)) source(f)
log <- start_run_log(paste0("10_site_dossier_", aoi_id))

md_table <- function(df) {
  if (!nrow(df)) return("_None._")
  esc <- function(x) gsub("\\|", "/", as.character(x))
  c(paste0("| ", paste(names(df), collapse = " | "), " |"),
    paste0("|", paste(rep("---", ncol(df)), collapse = "|"), "|"),
    apply(df, 1, function(r) paste0("| ", paste(esc(r), collapse = " | "), " |")))
}

tryCatch({
  check_pipeline_config()
  cfg <- read_project_config()
  utm <- sf::st_crs(cfg$analysis_crs)
  dcfg <- yaml::read_yaml("config/dossier.yaml")
  defs <- yaml::read_yaml("config/aois/aoi_definitions.yaml")
  d <- defs$aois[[aoi_id]]
  if (is.null(d)) stop("Unknown aoi_id '", aoi_id, "'. Known: ", paste(names(defs$aois), collapse = ", "))
  if (!identical(d$status, "approved")) stop("AOI '", aoi_id, "' has status '", d$status, "', not approved.")
  aoi_path <- file.path("config/aois", paste0(aoi_id, ".geojson"))
  forests_path <- "data/processed/fsgeodata/arizona_forests/az_national_forests_epsg26912.gpkg"
  bs_dir <- "data/extracted/burnseverity/arizona_forests"
  bs_files <- file.path(bs_dir, paste0(c("mtbs_burn_area_boundary", "ravg_perimeters", "baer_assessment_boundary",
                                         "baer_soil_burn_severity"), ".gpkg"))
  for (req in c(aoi_path, forests_path, bs_files)) if (!file.exists(req)) stop("Required input missing: ", req)

  aoi <- sf::st_read(aoi_path, quiet = TRUE)
  aoi_u <- sf::st_transform(aoi, utm)
  aoi_g <- sf::st_union(sf::st_geometry(aoi_u))
  aoi_km2 <- as.numeric(sf::st_area(aoi_g)) / 1e6
  forests <- sf::st_read(forests_path, quiet = TRUE)
  sensitive <- length(d$sensitive_site_cn) > 0
  pad <- dcfg$pad_m
  vb <- sf::st_bbox(aoi_g) + c(-pad, -pad, pad, pad)
  vb4326 <- round(as.numeric(sf::st_bbox(sf::st_transform(sf::st_as_sfc(vb), 4326))), 5)
  in_forest <- sf::st_intersection(aoi_g, sf::st_union(forests))
  pct_forest <- if (length(in_forest)) 100 * as.numeric(sum(sf::st_area(in_forest))) / 1e6 / aoi_km2 else 0
  log(sprintf("AOI %s: %.2f km2, %.1f%% in forest, sensitive=%s", aoi_id, aoi_km2, pct_forest, sensitive))
  inputs <- c(aoi_path, forests_path)
  gaps <- character(0)

  # ── Trails (roads: no source registered) ─────────────────────────────────
  rec_reg <- registry_get("fsgeodata_recreation")
  tp <- fetch_arcgis_layer("fsgeodata_recreation", "trail_mapserver", 0, aoi = aoi_id, name = "trails",
                           bbox = vb4326, fields = "trail_name,trail_no,trail_type,trail_class,gis_miles", log = log)
  trails <- sf::st_transform(sf::st_read(tp, quiet = TRUE), utm)
  trails_in <- if (nrow(trails)) trails[lengths(sf::st_intersects(trails, aoi_g)) > 0, ] else trails
  trail_km <- if (nrow(trails_in)) as.numeric(sum(sf::st_length(sf::st_intersection(sf::st_geometry(trails_in), aoi_g)))) / 1000 else 0
  log("trails: ", nrow(trails_in), " NFS trail segments intersect the AOI, ", round(trail_km, 1), " km inside")
  inputs <- c(inputs, rec_reg$endpoints$trail_mapserver)
  gaps <- c(gaps, "Roads: no road source is registered; the location map shows NFS trails only.")

  # Recreation sites that define the AOI (sensitive sites are never drawn or named).
  sites <- NULL
  if (identical(d$method, "recsite_buffer")) {
    gdb <- download_gdb_zip(rec_reg$endpoints$recsite_gdb, source = "fsgeodata_recreation", aoi = "national", log = log)
    rs <- sf::st_read(gdb, quiet = TRUE); names(rs) <- tolower(names(rs)); sf::st_geometry(rs) <- "shape"
    sites <- sf::st_transform(rs[rs$site_cn %in% setdiff(d$site_cn, d$sensitive_site_cn), ], utm)
  }

  # ── Fire history ─────────────────────────────────────────────────────────
  s2_old <- sf::sf_use_s2(FALSE)
  rd <- function(p) sf::st_transform(sf::st_read(p, quiet = TRUE), utm)
  hit <- function(x) x[lengths(sf::st_intersects(x, aoi_g)) > 0, ]
  mtbs <- hit(rd(bs_files[1])); ravg <- hit(rd(bs_files[2])); baer <- hit(rd(bs_files[3])); sbs <- hit(rd(bs_files[4]))
  inputs <- c(inputs, bs_files)
  area_in <- function(x) vapply(seq_len(nrow(x)), function(i) {
    g <- sf::st_intersection(sf::st_make_valid(sf::st_geometry(x[i, ])), aoi_g)
    if (length(g)) as.numeric(sum(sf::st_area(g))) / 1e6 else 0
  }, 0)
  ymd <- function(v) format(as.Date(as.character(v), "%Y%m%d"))
  fires <- rbind(
    if (nrow(mtbs)) data.frame(source = "MTBS", fire = mtbs$FIRE_NAME, year = as.integer(mtbs$YEAR),
                               ignition = ymd(mtbs$IG_DATE), fire_acres = round(mtbs$ACRES),
                               km2_in_aoi = area_in(mtbs)),
    if (nrow(ravg)) data.frame(source = "RAVG", fire = ravg$FIRE_NAME, year = as.integer(ravg$FIRE_YEAR),
                               ignition = "", fire_acres = round(ravg$ACRES), km2_in_aoi = area_in(ravg)),
    if (nrow(baer)) data.frame(source = "BAER", fire = baer$BAER_NAME, year = as.integer(format(baer$IG_DATE, "%Y", tz = "UTC")),
                               ignition = format(baer$IG_DATE, "%Y-%m-%d", tz = "UTC"),
                               fire_acres = round(baer$GIS_ACRES), km2_in_aoi = area_in(baer))
  )
  if (is.null(fires)) fires <- data.frame(source = character(), fire = character(), year = integer(), ignition = character(),
                                          fire_acres = numeric(), km2_in_aoi = numeric())
  fires <- fires[order(fires$year, fires$source), ]
  fires$pct_of_aoi <- round(100 * fires$km2_in_aoi / aoi_km2, 1)
  fires$km2_in_aoi <- round(fires$km2_in_aoi, 2)
  log("fires: ", nrow(fires), " records (MTBS ", nrow(mtbs), ", RAVG ", nrow(ravg), ", BAER ", nrow(baer),
      "); BAER soil burn severity polygons in AOI: ", nrow(sbs))

  # Severity rasters: RAVG mosaics for RAVG fire years (2012 onward).
  sev <- list()
  for (y in sort(unique(fires$year[fires$source == "RAVG"]))) {
    p <- fetch_ravg_window(aoi_u, aoi_id, y, product = dcfg$ravg_product, pad_m = pad, log = log)
    sev[[as.character(y)]] <- p
    inputs <- c(inputs, attr(p, "url"))
  }
  fires$severity_map <- ifelse(fires$source == "RAVG" & as.character(fires$year) %in% names(sev),
                               paste0("RAVG ", toupper(dcfg$ravg_product), " ", fires$year),
                               ifelse(fires$source == "BAER" & nrow(sbs) > 0, "BAER soil burn severity", "none"))
  ravg_keys <- paste(toupper(fires$fire[fires$source == "RAVG"]), fires$year[fires$source == "RAVG"])
  no_sev <- fires[fires$source == "MTBS" & !paste(toupper(fires$fire), fires$year) %in% ravg_keys, ]
  if (nrow(no_sev)) {
    gaps <- c(gaps, paste0("No severity map for ", nrow(no_sev), " MTBS fire(s): ",
                           paste(sprintf("%s %d", no_sev$fire, no_sev$year), collapse = "; "),
                           ". MTBS thematic mosaics are unavailable (registry mtbs_severity_mosaics: failed); ",
                           "RAVG covers 2012 onward and only fires it assessed."))
  }
  if (sensitive) {
    # PI 2026-12-03: no site-level impact detail at the sensitive site in public
    # outputs. Fires are listed for the AOI as a whole, with no burned area.
    fires$km2_in_aoi <- NULL; fires$pct_of_aoi <- NULL
  }

  # ── RAP cover ────────────────────────────────────────────────────────────
  rp <- fetch_rap(aoi, aoi_id, endpoint = "cover", mask = TRUE, log = log)
  inputs <- c(inputs, registry_get("rap")$endpoints$cover)
  m <- jsonlite::fromJSON(rp)$properties$cover
  rap <- as.data.frame(m[-1, , drop = FALSE], stringsAsFactors = FALSE); names(rap) <- m[1, ]
  rap[] <- lapply(rap, as.numeric)
  groups <- names(dcfg$rap_groups)
  if (!all(c("year", groups) %in% names(rap))) stop("RAP response lacks columns: ", paste(setdiff(groups, names(rap)), collapse = ","))
  log("RAP cover: ", nrow(rap), " years, ", min(rap$year), " to ", max(rap$year))

  # ── Sentinel-2 true colour ───────────────────────────────────────────────
  items <- fetch_stac(vb4326, dcfg$s2_window, aoi_id, log = log)
  tci <- fetch_s2_tci_window(aoi, aoi_id, items, max_scene_cloud = dcfg$s2_max_scene_cloud,
                             max_aoi_cloud_pct = dcfg$s2_max_aoi_cloud_pct,
                             scl_cloud_classes = unlist(dcfg$s2_scl_cloud_classes),
                             scl_snow_classes = unlist(dcfg$s2_scl_snow_classes),
                             max_aoi_snow_pct = dcfg$s2_max_aoi_snow_pct,
                             max_candidates = dcfg$s2_max_candidates, pad_m = pad, log = log)
  if (is.null(tci)) {
    gaps <- c(gaps, sprintf("Imagery: no Sentinel-2 scene in %s met the cloud and snow limits (first %d candidates).",
                            dcfg$s2_window, dcfg$s2_max_candidates))
  } else {
    inputs <- c(inputs, attr(tci, "href"))
  }

  # ── Lidar availability (listing only) ────────────────────────────────────
  lp <- fetch_lidar_listing(aoi, aoi_id, log = log)
  inputs <- c(inputs, registry_get("lidar_3dep")$endpoints$tnm_products_api)
  li <- jsonlite::read_json(lp, simplifyVector = FALSE)$items
  lid <- if (length(li)) {
    tiles <- do.call(rbind, lapply(li, function(x) data.frame(
      title = x$title, source_id = x$sourceId %||% NA, bytes = as.numeric(x$sizeInBytes %||% NA),
      published = x$publicationDate %||% NA,
      minx = x$boundingBox$minX, miny = x$boundingBox$minY, maxx = x$boundingBox$maxX, maxy = x$boundingBox$maxY)))
    boxes <- sf::st_sfc(lapply(seq_len(nrow(tiles)), function(i) sf::st_polygon(list(matrix(c(
      tiles$minx[i], tiles$miny[i], tiles$maxx[i], tiles$miny[i], tiles$maxx[i], tiles$maxy[i],
      tiles$minx[i], tiles$maxy[i], tiles$minx[i], tiles$miny[i]), ncol = 2, byrow = TRUE)))), crs = 4326)
    tiles <- tiles[lengths(sf::st_intersects(sf::st_transform(boxes, utm), aoi_g)) > 0, ]
    tiles <- tiles[!duplicated(tiles$source_id), ]
    tiles$project <- sub("^USGS Lidar Point Cloud (\\S+) .*$", "\\1", tiles$title)
    do.call(rbind, lapply(split(tiles, tiles$project), function(t) {
      yr <- regmatches(t$project[1], regexpr("(19|20)[0-9]{2}", t$project[1]))
      data.frame(project = t$project[1], year_in_project_name = if (length(yr)) yr else "not stated",
                 tiles = nrow(t), total_GB = round(sum(t$bytes, na.rm = TRUE) / 1e9, 2),
                 published = paste(unique(range(substr(t$published, 1, 10))), collapse = " to "))
    }))
  } else data.frame(project = character(), year_in_project_name = character(), tiles = integer(),
                    total_GB = numeric(), published = character())
  if (nrow(lid)) lid <- lid[order(lid$year_in_project_name, decreasing = TRUE), ]
  log("lidar: ", sum(lid$tiles), " tiles in ", nrow(lid), " project(s), ", sum(lid$total_GB), " GB (listed, not downloaded)")
  if (!nrow(lid)) gaps <- c(gaps, "Lidar: TNM lists no LPC tiles intersecting this AOI.")
  if (nrow(lid) > 1) gaps <- c(gaps, "Lidar: tiles come from more than one project; the coverage and dates differ by project.")
  sf::sf_use_s2(s2_old)

  # ── AOI-specific gaps and caveats ────────────────────────────────────────
  if (pct_forest < 99.5) gaps <- c(gaps, sprintf("%.0f%% of the AOI lies outside the national forest boundary.", 100 - pct_forest))
  if (aoi_id == "pusch_ridge") gaps <- c(gaps, "The Forest Service lists the Pusch Ridge Wilderness boundary as \"Provisional, Subject to Change\".")
  if (aoi_id == "madera_creek") gaps <- c(gaps, "There is no NHD feature named \"Madera Creek\"; the AOI is the Madera Canyon Wash HUC12 (PI accepted).")
  if (sensitive) gaps <- c(gaps, "This AOI includes a culturally sensitive site. Site-level detail is withheld (PI, 2026-12-03); fires are listed for the AOI as a whole.")
  if (!nrow(sbs)) gaps <- c(gaps, "BAER soil burn severity: none in the AOI (the BAER layers cover fires from 2024 onward).")
  gaps <- c(gaps, "RAP is a modelled rangeland product (30 m); the cover values are model estimates and have not been validated here, especially for tree cover in forest.",
            "RAP licence and citation terms are not yet recorded in the registry.")

  # ── Data sources and attribution (PI, 2026-12-04) ────────────────────────
  # Every committed dossier names its sources. Sentinel-2 wording follows the
  # Copernicus legal notice (registry sentinel2_l2a$licence); the imagery is
  # cropped, mosaicked and stretched, so it is "modified".
  none <- function(src) if (any(fires$source == src)) "" else " Searched; no records in this AOI."
  attrib <- c(
    if (!is.null(tci)) sprintf("Sentinel-2: Contains modified Copernicus Sentinel data %s (Level-2A scene %s, via Earth Search, Element 84).",
                               substr(attr(tci, "datetime"), 1, 4), attr(tci, "item_id")),
    "RAP: Rangeland Analysis Platform v3 vegetation cover (rangelands.app). Citation and licence terms are not yet recorded in the registry.",
    paste0("MTBS: Monitoring Trends in Burn Severity burned area boundaries (USGS and USDA Forest Service), via USDA Forest Service FSGeodata; use constraint: acknowledge the information source.", none("MTBS")),
    paste0("RAVG: USDA Forest Service Rapid Assessment of Vegetation Condition after Wildfire (GTAC); perimeters via FSGeodata",
           if (length(sev)) paste0(", CBI-4 national mosaic(s) ", paste(names(sev), collapse = ", "), " via the FSGeodata Raster Gateway") else "", ".", none("RAVG")),
    paste0("BAER: USDA Forest Service Burned Area Emergency Response assessment boundaries and soil burn severity, via FSGeodata.", none("BAER")),
    "USGS: 3D Elevation Program (3DEP) lidar tile listing, via The National Map (TNM Access API).",
    if (identical(d$method, "wbd_huc12")) "USGS: Watershed Boundary Dataset (WBD) HUC12 unit defining the AOI, via The National Map.",
    "USDA Forest Service (FSGeodata / EDW): administrative forest boundaries and National Forest System trails.",
    if (identical(d$method, "recsite_buffer")) "USDA Forest Service: recreation sites (Rec_Infra_RecSite) defining the AOI.",
    if (identical(d$method, "wilderness")) "USDA Forest Service: National Wilderness Areas boundary defining the AOI."
  )
  credit <- paste0(if (!is.null(tci)) paste0("Contains modified Copernicus Sentinel data ", substr(attr(tci, "datetime"), 1, 4), ". ") else "",
                   "Also: RAP v3; MTBS; RAVG (USDA FS); BAER (USDA FS); USGS 3DEP/TNM",
                   if (identical(d$method, "wbd_huc12")) ", WBD" else "", "; USDA Forest Service FSGeodata. Full attribution in the markdown page.")

  # ── PNG panel ────────────────────────────────────────────────────────────
  out_dir <- file.path("outputs/dossiers", aoi_id)
  dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
  png_path <- file.path(out_dir, paste0(aoi_id, "_dossier_panel.png"))  # distinct stem: write_meta() names metadata by stem
  ink <- "#1f1f1f"; ink2 <- "#5c5c5c"; fill <- "#9fc49a"; accent <- "#b4451f"; grid <- "#e6e6e6"
  png(png_path, width = 4200, height = 2900, res = 250)
  par(family = "sans", col.axis = ink2, fg = ink2)
  xl <- vb[c("xmin", "xmax")]; yl <- vb[c("ymin", "ymax")]
  panel_title <- function(t, s) { title(main = t, adj = 0, cex.main = 0.95, col.main = ink, line = 1.5)
    mtext(s, side = 3, adj = 0, line = 0.4, cex = 0.55, col = ink2) }
  scalebar <- function(xr, yr) {
    sl <- 10^floor(log10(diff(xr) / 4)); if (diff(xr) / sl > 8) sl <- sl * 2
    sx <- xr[1] + 0.05 * diff(xr); sy <- yr[1] + 0.05 * diff(yr)
    segments(sx, sy, sx + sl, sy, lwd = 2, col = ink, lend = 1)
    text(sx + sl / 2, sy, if (sl >= 1000) paste(sl / 1000, "km") else paste(sl, "m"), pos = 3, cex = 0.55, col = ink)
  }

  # Header.
  par(fig = c(0, 1, 0.93, 1), mar = c(0, 1, 0, 1)); plot.new()
  text(0, 0.62, paste0("Site dossier: ", aoi_id), adj = 0, cex = 1.5, font = 2, col = ink)
  text(0, 0.12, sprintf("%s · %.2f km² · %.0f%% in %s NF · AOI status: %s · built %s from %s",
                        d$method, aoi_km2, pct_forest, paste(unique(sf::st_drop_geometry(forests)$short_name[
                          lengths(sf::st_intersects(forests, aoi_g)) > 0]), collapse = ", "),
                        d$status, format(Sys.time(), "%Y-%m-%d", tz = "UTC"), basename(aoi_path)), adj = 0, cex = 0.7, col = ink2)

  # 1. Location.
  par(fig = c(0, 0.33, 0.47, 0.93), new = TRUE, mar = c(1, 1, 3, 1))
  plot(sf::st_geometry(forests), col = fill, border = "#ffffff", xlim = xl, ylim = yl, axes = FALSE)
  if (nrow(trails)) plot(sf::st_geometry(trails), col = "#3d3d3d", lwd = 1.1, add = TRUE)
  plot(aoi_g, col = NA, border = accent, lwd = 2.4, add = TRUE)
  if (!is.null(sites) && nrow(sites)) {
    points(sf::st_coordinates(sites), pch = 21, bg = accent, col = "#ffffff", cex = 1.3, lwd = 1.2)
  }
  box(col = "#d9d9d9"); scalebar(xl, yl)
  panel_title("Location", sprintf("AOI outline (red), forest (green), NFS trails (dark lines; %.1f km inside AOI)%s",
                                  trail_km, if (!is.null(sites)) ", defining sites (dots)" else ""))
  legend("topright", legend = c("AOI", "National forest", "NFS trail"), col = c(accent, fill, "#3d3d3d"),
         lwd = c(2.4, NA, 1.1), pch = c(NA, 15, NA), pt.cex = 1.6, bty = "o", bg = "#ffffffcc", box.col = NA,
         cex = 0.6, text.col = ink)

  # 2. Sentinel-2 true colour.
  par(fig = c(0.33, 0.66, 0.47, 0.93), new = TRUE, mar = c(1, 1, 3, 1))
  if (!is.null(tci)) {
    r <- terra::rast(tci)
    # The TCI COG declares 0 as no-data, so a band that is truly 0 (deep shadow,
    # dark shrubs in the blue band) reads as NA, and plotRGB would paint the
    # whole pixel as NA. Put those band values back to 0 before drawing.
    # Linear stretch is for display only.
    r[is.na(r)] <- 0
    terra::plotRGB(r, r = 1, g = 2, b = 3, axes = FALSE, mar = c(1, 1, 3, 1), add = FALSE, stretch = "lin")
    plot(sf::st_transform(aoi_g, terra::crs(r)), col = NA, border = "#ffffff", lwd = 2.2, add = TRUE)
    panel_title("Sentinel-2 true colour", sprintf("%s · %s · scene cloud %.1f%% · AOI cloud %.2f%%, snow %.2f%% · stretched",
                                                  attr(tci, "item_id"), substr(attr(tci, "datetime"), 1, 10),
                                                  attr(tci, "scene_cloud"), attr(tci, "aoi_cloud_pct"), attr(tci, "aoi_snow_pct")))
  } else { plot.new(); panel_title("Sentinel-2 true colour", "No scene met the cloud and snow limits") }

  # 3. Burn severity.
  par(fig = c(0.66, 1, 0.47, 0.93), new = TRUE, mar = c(1, 1, 3, 1))
  plot(sf::st_geometry(forests), col = "#f2f2f2", border = "#ffffff", xlim = xl, ylim = yl, axes = FALSE)
  sev_cols <- unlist(dcfg$ravg_colours)
  if (length(sev)) {
    y <- names(sev)[length(sev)]
    sr <- terra::project(terra::rast(sev[[y]]), cfg$analysis_crs, method = "near")
    sr <- terra::mask(sr, terra::vect(sf::st_as_sf(aoi_g)))  # severity shown inside the AOI only
    v <- terra::values(sr, mat = FALSE)
    cm <- matrix(ifelse(as.character(v) %in% names(sev_cols), sev_cols[as.character(v)], NA_character_),
                 nrow = terra::nrow(sr), byrow = TRUE)
    e <- as.vector(terra::ext(sr))
    rasterImage(as.raster(cm), e[1], e[3], e[2], e[4], interpolate = FALSE)
    plot(aoi_g, col = NA, border = ink, lwd = 2, add = TRUE)
    lv <- names(sev_cols)[names(sev_cols) %in% unique(as.character(v))]
    legend("topright", legend = unlist(dcfg$ravg_classes)[lv], fill = sev_cols[lv], border = NA, bty = "o",
           bg = "#ffffffe6", box.col = NA, cex = 0.55, text.col = ink)
    panel_title("Burn severity", sprintf("RAVG %s %s (%s), inside the AOI; outside fire perimeters left blank%s",
                                         toupper(dcfg$ravg_product), y,
                                         paste(unique(fires$fire[fires$source == "RAVG" & fires$year == as.integer(y)]), collapse = ", "),
                                         if (length(sev) > 1) paste0("; other years in the markdown") else ""))
  } else if (nrow(sbs)) {
    sbs_cls <- c("Very Low or Unburned" = "1", "Low" = "2", "Moderate" = "3", "High" = "4")
    plot(sf::st_geometry(sbs), col = sev_cols[sbs_cls[sbs$SOIL_BURN_SEVERITY]], border = NA, add = TRUE)
    plot(aoi_g, col = NA, border = ink, lwd = 2, add = TRUE)
    panel_title("Burn severity", "BAER soil burn severity polygons")
  } else {
    plot(aoi_g, col = NA, border = ink, lwd = 2, add = TRUE)
    msg <- if (nrow(fires)) "No severity raster or BAER polygons for the fires in this AOI" else "No recorded fires in this AOI"
    legend("top", legend = msg, bty = "o", bg = "#ffffffe6", box.col = NA, cex = 0.7, text.col = ink2)
    panel_title("Burn severity", "RAVG (2012 onward) and BAER (2024 onward) only; MTBS mosaics unavailable")
  }
  box(col = "#d9d9d9"); scalebar(xl, yl)

  # 4. RAP cover time series.
  par(fig = c(0, 0.66, 0, 0.47), new = TRUE, mar = c(4.6, 3.6, 3, 1))
  yr <- range(rap$year); ymax <- max(unlist(rap[groups]), na.rm = TRUE) * 1.3
  plot(NA, xlim = yr, ylim = c(0, ymax), xlab = "", ylab = "", axes = FALSE)
  abline(h = pretty(c(0, ymax)), col = grid, lwd = 0.8)
  axis(1, at = pretty(yr), cex.axis = 0.65, col = NA, col.ticks = grid); axis(2, las = 1, cex.axis = 0.65, col = NA)
  mtext("Cover (%)", side = 2, line = 2.4, cex = 0.6, col = ink2)
  fy <- unique(fires[, c("fire", "year")])
  for (y in sort(unique(fy$year))) {
    abline(v = y, col = "#9c9c9c", lty = 2, lwd = 1)
    text(y, ymax, paste(unique(fy$fire[fy$year == y]), collapse = "/"), srt = 90, adj = c(1, -0.3), cex = 0.45, col = ink2)
  }
  cols <- unlist(dcfg$rap_colours)
  for (g in groups) lines(rap$year, rap[[g]], col = cols[[g]], lwd = 2)
  # Legend below the axis, so the fire labels along the top stay clear.
  legend("bottom", legend = unlist(dcfg$rap_groups)[groups], col = cols[groups], lwd = 2, bty = "n", cex = 0.6,
         text.col = ink, ncol = 5, inset = c(0, -0.22), xpd = TRUE)
  panel_title("Vegetation cover (RAP v3, AOI mean, rangeland mask on)",
              sprintf("%d to %d; dashed lines: fire years from MTBS/RAVG/BAER", yr[1], yr[2]))

  # 5. Summary text.
  par(fig = c(0.66, 1, 0, 0.47), new = TRUE, mar = c(1, 1, 3, 1)); plot.new()
  panel_title("Fires, lidar and data gaps", "Full tables in the markdown page")
  txt <- c(sprintf("Fires intersecting AOI: %d record(s) (MTBS %d, RAVG %d, BAER %d)", nrow(fires), nrow(mtbs), nrow(ravg), nrow(baer)),
           if (nrow(fires)) paste0("  ", paste(sprintf("%s %d", unique(fires[, c("fire", "year")])$fire,
                                                       unique(fires[, c("fire", "year")])$year), collapse = "; ")),
           sprintf("Lidar (listed, not downloaded): %d tiles, %.2f GB", sum(lid$tiles), sum(lid$total_GB)),
           if (nrow(lid)) paste0("  ", paste(sprintf("%s (%s)", lid$project, lid$year_in_project_name), collapse = "; ")),
           "Data gaps:", paste0("  - ", gaps))
  wrapped <- unlist(lapply(txt, function(s) strwrap(s, width = 92, exdent = 4)))
  text(0, 1, paste(wrapped, collapse = "\n"), adj = c(0, 1), cex = 0.56, col = ink, family = "sans")
  # Source credit at the top right of the header band (empty there).
  par(fig = c(0, 1, 0.93, 1), new = TRUE, mar = c(0, 1, 0, 1)); plot.new()
  text(1, 0.62, paste(strwrap(credit, 110), collapse = "\n"), adj = c(1, 0.5), cex = 0.5, col = ink2)
  dev.off()
  log("wrote ", png_path)

  # ── Markdown page ────────────────────────────────────────────────────────
  md_path <- file.path(out_dir, paste0(aoi_id, "_dossier.md"))
  md <- c(paste0("# Site dossier: ", aoi_id), "",
          sprintf("![dossier panel](%s)", basename(png_path)), "",
          sprintf("- AOI: %s (%s), %.2f km², %.0f%% inside the national forest. Status: %s.",
                  basename(aoi_path), d$method, aoi_km2, pct_forest, d$status),
          paste0("- Provenance: ", gsub("\\s+", " ", if (sensitive) "Recreation-site AOI (1 km buffers); see config/aois/aoi_definitions.yaml." else d$review)),
          sprintf("- Built %s by scripts/10_site_dossier.R at commit %s.", format(Sys.time(), "%Y-%m-%d %H:%M UTC", tz = "UTC"),
                  getOption("usfsaz.pipeline_version")), "",
          "## Fire history", "",
          if (sensitive) "_Fires are listed for the AOI as a whole. Burned area within the AOI is withheld because the AOI includes a culturally sensitive site (PI, 2026-12-03)._" else
            "_fire_acres is the whole fire, from the source attribute. km2_in_aoi uses the source perimeter, made valid for the area calculation only._",
          "", md_table(fires), "",
          "## Lidar availability (USGS 3DEP via TNM Access; listed, nothing downloaded)", "",
          "_Tiles whose bounding box intersects the AOI. year_in_project_name is parsed from the USGS project name; published is the TNM publication date._",
          "", md_table(lid), "",
          sprintf("Total: %d tiles, %.2f GB.", sum(lid$tiles), sum(lid$total_GB)), "",
          "## Vegetation cover (RAP v3, AOI mean, %)", "",
          md_table(cbind(year = rap$year, round(rap[groups], 1))[rap$year %in% c(min(rap$year), seq(1990, 2025, 5), max(rap$year)), ]),
          "", "_Every fifth year shown; the full series is in the cached RAP response and plotted in the panel._", "",
          "## Data gaps and caveats", "", paste0("- ", gaps), "",
          "## Data sources and attribution", "", paste0("- ", attrib), "")
  if (length(sev) > 1) md <- c(md, "## Other severity years", "", paste0("- RAVG ", names(sev), ": ", unlist(sev)), "")
  writeLines(md, md_path)
  log("wrote ", md_path)

  for (p in c(png_path, md_path)) {
    write_meta(p, input_sources = unique(inputs),
               notes = paste0("Site dossier for AOI '", aoi_id, "'. Fire records intersect the AOI (planar GEOS, ", cfg$analysis_crs,
                              "). Rasters are read by window only. Lidar is listed only.",
                              if (sensitive) " Sensitive-site rule applied: no site markers or names, and no burned area in the AOI." else ""),
               extra = list(aoi_id = aoi_id, crs = cfg$analysis_crs, n_fire_records = nrow(fires),
                            n_lidar_tiles = sum(lid$tiles), lidar_total_GB = sum(lid$total_GB),
                            s2_item = if (!is.null(tci)) attr(tci, "item_id") else NA,
                            source_registry_entries = c("burnseverity", "ravg_rasters", "rap", "sentinel2_l2a",
                                                        "lidar_3dep", "fsgeodata_recreation", "fsgeodata")))
  }
  log("SUCCESS")
  message(sprintf("Script 10 complete: %d records processed, 0 excluded, 0 unknown", nrow(fires)))
}, error = function(e) {
  log("FAILURE: ", conditionMessage(e))
  quit(status = 1)
})
