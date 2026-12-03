# 02_map_forests.R
# Map of the six Arizona national forests from the processed boundaries.
# Output: outputs/maps/az_national_forests.png plus .meta.json (gitignored,
# regenerated from code).
#
# Run from the project root:  Rscript scripts/02_map_forests.R

source("R/pipeline_config.R")
for (f in list.files("R", pattern = "^fetch_.*\\.R$", full.names = TRUE)) source(f)
log <- start_run_log("02_map_forests")

tryCatch({
  check_pipeline_config()
  in_path <- "data/processed/fsgeodata/arizona_forests/az_national_forests_epsg26912.gpkg"
  if (!file.exists(in_path)) stop("Required input missing: ", in_path, ". Run scripts/01_fetch_forest_boundaries.R first.")
  cfg <- read_project_config()
  x <- sf::st_read(in_path, quiet = TRUE)
  if (sf::st_crs(x) != sf::st_crs(cfg$analysis_crs)) stop("Input CRS is not the analysis CRS ", cfg$analysis_crs)
  log("read ", nrow(x), " forests from ", in_path)

  # Identity is carried by direct labels, not colour: one fill for all forests,
  # since no 6-hue palette passes all-pairs colour-vision checks and on a map
  # any two forests can be adjacent.
  fill   <- "#9fc49a"
  edge   <- "#ffffff"
  ink    <- "#1f1f1f"
  ink2   <- "#5c5c5c"

  dir.create("outputs/maps", recursive = TRUE, showWarnings = FALSE)
  out_path <- "outputs/maps/az_national_forests.png"
  png(out_path, width = 2000, height = 2300, res = 250)
  op <- par(mar = c(3.2, 3.2, 3.2, 1), family = "sans", col.axis = ink2, fg = ink2)
  bb <- sf::st_bbox(x)
  plot(sf::st_geometry(x), col = fill, border = edge, lwd = 2.2,
       xlim = bb[c("xmin", "xmax")], ylim = bb[c("ymin", "ymax")],
       axes = TRUE, graticule = sf::st_crs(4326),
       cex.axis = 0.7, main = "")
  title(main = "Arizona national forests (administrative boundaries)",
        col.main = ink, cex.main = 1.05, font.main = 2, adj = 0, line = 1.6)
  mtext(sprintf("NAD83 / UTM zone 12N (%s). Source: USDA Forest Service FSGeodata, Administrative Forest Boundaries.",
                cfg$analysis_crs), side = 3, adj = 0, line = 0.5, cex = 0.62, col = ink2)

  # Label each forest at its largest polygon part (bold), and also label any
  # other part holding at least `min_part_share` of the forest's area (plain,
  # smaller), so disjunct units such as the southern Kaibab districts are not
  # mistaken for a neighbour.
  min_part_share <- 0.15
  lab <- sub(" National Forests?$", "", x$FORESTNAME)
  for (i in seq_len(nrow(x))) {
    parts <- sf::st_cast(sf::st_geometry(x[i, ]), "POLYGON")
    a <- as.numeric(sf::st_area(parts))
    ord <- order(a, decreasing = TRUE)
    keep <- ord[a[ord] / sum(a) >= min_part_share | seq_along(ord) == 1]
    xy <- sf::st_coordinates(sf::st_point_on_surface(parts[keep]))
    text(xy[1, 1], xy[1, 2], labels = lab[i], cex = 0.78, col = ink, font = 2)
    if (nrow(xy) > 1) text(xy[-1, 1], xy[-1, 2], labels = lab[i], cex = 0.62, col = ink, font = 1)
  }

  # Scale bar (100 km) in projected metres.
  sx <- bb[["xmin"]] + 0.04 * (bb[["xmax"]] - bb[["xmin"]])
  sy <- bb[["ymin"]] + 0.03 * (bb[["ymax"]] - bb[["ymin"]])
  segments(sx, sy, sx + 1e5, sy, lwd = 2, col = ink, lend = 1)
  text(sx + 5e4, sy, "100 km", pos = 3, cex = 0.65, col = ink)
  par(op)
  dev.off()
  log("wrote ", out_path)

  meta_path <- write_meta(
    out_path,
    input_sources = c(in_path,
                      sub("\\.gpkg$", ".meta.json", in_path)),
    notes = paste0("Single fill for all forests; identity by direct label. ",
                   "Bold label on the largest part of each forest; plain label on any other part >= 15% of its forest area. ",
                   "Coronado shown as its full administrative boundary (not clipped to Arizona)."),
    extra = list(crs = cfg$analysis_crs, n_features = nrow(x))
  )
  log("wrote ", meta_path)
  log("SUCCESS")
  message(sprintf("Script 02 complete: %d records processed, 0 excluded, 0 unknown", nrow(x)))
}, error = function(e) {
  log("FAILURE: ", conditionMessage(e))
  quit(status = 1)
})
