# 05_map_aois.R
# Overview of the provisional focus-site AOIs (config/aois/*.geojson) with the
# six forest boundaries: one PNG with a state panel and a zoom panel for each
# built AOI, plus a table of AOI areas and the share inside the forests.
# Unresolved AOIs (cave_creek) are shown as candidate points from
# outputs/aois/<id>_candidates.csv.
# Outputs: outputs/maps/focus_aois_overview.png and outputs/aois/aoi_areas.csv,
# each with a .meta.json.
#
# Needs the outputs of 01 and 04. Run from the project root:
#   Rscript scripts/05_map_aois.R

source("R/pipeline_config.R")
for (f in list.files("R", pattern = "^fetch_.*\\.R$", full.names = TRUE)) source(f)
log <- start_run_log("05_map_aois")

tryCatch({
  check_pipeline_config()
  forests_path <- "data/processed/fsgeodata/arizona_forests/az_national_forests_epsg26912.gpkg"
  def_path <- "config/aois/aoi_definitions.yaml"
  for (req in c(forests_path, def_path)) if (!file.exists(req)) stop("Required input missing: ", req)
  cfg <- read_project_config()
  utm <- sf::st_crs(cfg$analysis_crs)
  defs <- yaml::read_yaml(def_path)
  forests <- sf::st_read(forests_path, quiet = TRUE)

  ids <- names(defs$aois)
  built <- ids[vapply(defs$aois, function(d) !identical(d$status, "unresolved"), TRUE)]
  aoi_files <- file.path("config/aois", paste0(built, ".geojson"))
  missing <- aoi_files[!file.exists(aoi_files)]
  if (length(missing)) stop("Required input missing: ", paste(missing, collapse = ", "), ". Run scripts/04_define_aois.R first.")
  aois <- do.call(rbind, lapply(aoi_files, function(p) sf::st_transform(sf::st_read(p, quiet = TRUE), utm)))
  log("read ", nrow(aois), " AOIs: ", paste(aois$aoi_id, collapse = ", "))

  # ── Area table ─────────────────────────────────────────────────────────────
  fu <- sf::st_union(forests)
  area <- as.numeric(sf::st_area(aois)) / 1e6
  inside <- vapply(seq_len(nrow(aois)), function(i) {
    x <- sf::st_intersection(sf::st_geometry(aois[i, ]), fu)
    if (length(x)) as.numeric(sum(sf::st_area(x))) / 1e6 else 0
  }, 0)
  fnames <- vapply(seq_len(nrow(aois)), function(i) {
    paste(forests$short_name[lengths(sf::st_intersects(forests, aois[i, ])) > 0], collapse = ";")
  }, "")
  tab <- data.frame(aoi_id = aois$aoi_id, status = aois$status, method = aois$method,
                    area_km2 = round(area, 2), area_in_forest_km2 = round(inside, 2),
                    pct_in_forest = round(100 * inside / area, 1), forest = fnames,
                    source_features = aois$feature_ids)
  for (id in setdiff(ids, built)) {
    tab <- rbind(tab, data.frame(aoi_id = id, status = defs$aois[[id]]$status, method = "none",
                                 area_km2 = NA, area_in_forest_km2 = NA, pct_in_forest = NA,
                                 forest = NA, source_features = "not built; see candidates"))
  }
  tab <- tab[match(ids, tab$aoi_id), ]
  dir.create("outputs/aois", recursive = TRUE, showWarnings = FALSE)
  tab_path <- "outputs/aois/aoi_areas.csv"
  utils::write.csv(tab, tab_path, row.names = FALSE)
  write_meta(tab_path, input_sources = c(aoi_files, forests_path),
             notes = paste0("AOI areas computed in ", cfg$analysis_crs,
                            ". area_in_forest is the intersection with the union of the six forest boundaries (unclipped administrative boundaries)."),
             extra = list(crs = cfg$analysis_crs, n_features = nrow(tab)))
  for (i in seq_len(nrow(tab))) log(paste(names(tab)[1:7], tab[i, 1:7], sep = "=", collapse = " | "))

  # ── Map ────────────────────────────────────────────────────────────────────
  # Identity by direct label; one accent for built AOIs. Candidates are hollow
  # markers, so status is carried by shape as well as colour.
  fill <- "#9fc49a"; edge <- "#ffffff"; ink <- "#1f1f1f"; ink2 <- "#5c5c5c"; accent <- "#b4451f"
  cand_paths <- file.path("outputs/aois", paste0(setdiff(ids, built), "_candidates.csv"))
  cand <- do.call(rbind, lapply(cand_paths[file.exists(cand_paths)], function(p) {
    x <- utils::read.csv(p, colClasses = c(gnis_id = "character"))
    x$aoi_id <- sub("_candidates\\.csv$", "", basename(p)); x
  }))
  cand_sf <- if (!is.null(cand)) sf::st_transform(sf::st_as_sf(cand, coords = c("centroid_lon", "centroid_lat"), crs = 4326), utm)

  dir.create("outputs/maps", recursive = TRUE, showWarnings = FALSE)
  out_path <- "outputs/maps/focus_aois_overview.png"
  png(out_path, width = 4200, height = 2200, res = 250)
  # Panels are placed with par(fig): sf's plot method does not follow layout().
  par(family = "sans", col.axis = ink2, fg = ink2)
  zoom_fig <- function(i) {  # 4 columns x 2 rows to the right of the state panel
    col <- (i - 1) %% 4; row <- (i - 1) %/% 4
    w <- (1 - 0.36) / 4
    c(0.36 + col * w, 0.36 + (col + 1) * w, 0.5 - row * 0.5, 1 - row * 0.5)
  }

  # State panel.
  par(fig = c(0, 0.355, 0, 1), mar = c(2.5, 2.5, 4, 0.5))
  bb <- sf::st_bbox(forests)
  plot(sf::st_geometry(forests), col = fill, border = edge, lwd = 1.5, axes = TRUE,
       graticule = sf::st_crs(4326), cex.axis = 0.6, xlim = bb[c(1, 3)], ylim = bb[c(2, 4)])
  title(main = "Focus-site AOIs (approved by the PI 2026-12-03)", adj = 0, cex.main = 1.0, col.main = ink, line = 2.4)
  mtext(sprintf("%s %s.", if (is.null(cand_sf)) "Filled (A): AOI, keyed in the list." else
                  "Filled (A): built AOI. Hollow (C): unresolved candidates, at the stream centroid.",
                cfg$analysis_crs), side = 3, adj = 0, line = 1.2, cex = 0.55, col = ink2)
  mtext("Forests: FSGeodata administrative boundaries. AOIs: WBD HUC12, FS recreation sites + 1 km, FS wilderness.",
        side = 3, adj = 0, line = 0.4, cex = 0.55, col = ink2)
  # Short labels at the markers (A1.. built, C1.. candidates) with a key in the
  # empty north-east corner; full names collide where sites are 3 km apart.
  pts <- sf::st_coordinates(sf::st_point_on_surface(sf::st_geometry(aois)))
  points(pts, pch = 21, bg = accent, col = edge, cex = 1.5, lwd = 1.5)
  akey <- paste0("A", seq_len(nrow(aois)))
  text(pts, labels = akey, pos = ifelse(aois$aoi_id %in% c("cochise_stronghold_west", "madera_creek", "riggs_lake"), 2, ifelse(aois$aoi_id == "pinery_creek", 3, 4)),
       cex = 0.62, col = ink, font = 2, offset = 0.45)
  key <- paste(akey, aois$aoi_id)
  if (!is.null(cand_sf)) {
    cp <- sf::st_coordinates(cand_sf)
    ckey <- paste0("C", seq_len(nrow(cp)))
    points(cp, pch = 21, bg = NA, col = accent, cex = 1.4, lwd = 1.8)
    text(cp, labels = ckey, pos = 1, cex = 0.58, col = ink2, offset = 0.5)
    key <- c(key, paste0(ckey, " cave_creek? GNIS ", cand_sf$gnis_id, " (", cand_sf$forest, ")"))
  }
  kx <- bb[["xmin"]] + 0.60 * diff(bb[c(1, 3)]); ky <- bb[["ymax"]] - 0.01 * diff(bb[c(2, 4)])
  text(kx, ky - (seq_along(key) - 1) * 0.026 * diff(bb[c(2, 4)]), key, adj = c(0, 1), cex = 0.55,
       col = ink, font = ifelse(grepl("^A", key), 2, 1))
  sx <- bb[["xmin"]] + 0.04 * diff(bb[c(1, 3)]); sy <- bb[["ymin"]] + 0.02 * diff(bb[c(2, 4)])
  segments(sx, sy, sx + 1e5, sy, lwd = 2, col = ink, lend = 1); text(sx + 5e4, sy, "100 km", pos = 3, cex = 0.6, col = ink)

  # Zoom panels, one per built AOI.
  for (i in seq_len(nrow(aois))) {
    a <- aois[i, ]
    abb <- sf::st_bbox(a); pad <- max(diff(abb[c(1, 3)]), diff(abb[c(2, 4)])) * 0.25 + 500
    xl <- c(abb[["xmin"]] - pad, abb[["xmax"]] + pad); yl <- c(abb[["ymin"]] - pad, abb[["ymax"]] + pad)
    par(fig = zoom_fig(i), new = TRUE, mar = c(1.2, 1.2, 3, 0.8))
    plot(sf::st_geometry(forests), col = fill, border = edge, lwd = 1.5, xlim = xl, ylim = yl, axes = FALSE)
    box(col = "#d9d9d9")
    plot(sf::st_geometry(a), col = grDevices::adjustcolor(accent, 0.25), border = accent, lwd = 2, add = TRUE)
    r <- tab[tab$aoi_id == a$aoi_id, ]
    title(main = a$aoi_id, adj = 0, cex.main = 0.85, col.main = ink, line = 1.5)
    mtext(sprintf("%s · %.1f km² · %.0f%% in forest", a$method, r$area_km2, r$pct_in_forest),
          side = 3, adj = 0, line = 0.5, cex = 0.5, col = ink2)
    sl <- 10^floor(log10(diff(xl) / 4)); if (diff(xl) / sl > 8) sl <- sl * 2
    sx <- xl[1] + 0.05 * diff(xl); sy <- yl[1] + 0.05 * diff(yl)
    segments(sx, sy, sx + sl, sy, lwd = 2, col = ink, lend = 1)
    text(sx + sl / 2, sy, if (sl >= 1000) paste(sl / 1000, "km") else paste(sl, "m"), pos = 3, cex = 0.5, col = ink)
  }
  dev.off()
  log("wrote ", out_path)
  write_meta(out_path, input_sources = c(aoi_files, forests_path, cand_paths[file.exists(cand_paths)]),
             notes = "State panel with AOI markers (filled) and any unresolved candidates (hollow), plus one zoom panel per built AOI. AOI status is in each AOI .meta.json.",
             extra = list(crs = cfg$analysis_crs, n_features = nrow(aois)))
  log("SUCCESS")
  message(sprintf("Script 05 complete: %d records processed, 0 excluded, %d unknown",
                  nrow(aois), length(setdiff(ids, built))))
}, error = function(e) {
  log("FAILURE: ", conditionMessage(e))
  quit(status = 1)
})
