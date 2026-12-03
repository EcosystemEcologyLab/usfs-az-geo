# Site dossiers prompt, 2026-12-03

Prompt received verbatim. When it arrived, the four STEP 0 items other than
the date range had already been done in the same session (SESSION_LOG
entries 18:29 to 18:57 UTC).

---

Next milestone for usfs-az-geo: a one-page site dossier for each focus area.
Follow CLAUDE.md and lab-principles throughout. Save this prompt as
logs/prompts/2026-12-03_site_dossiers.md. Log each step in SESSION_LOG.md,
commit and push after each step. If something fails or is ambiguous, stop and
report rather than working around it.

STEP 0: FINISH OPEN ITEMS
- Confirm scripts/03_fetch_burnseverity.R completed for all six datasets; log
  feature counts and the actual date range found in the data.
- Rebuild the lost "departures" list by comparing the repo with
  logs/prompts/2026-12-03_repo_setup.md; add it to SESSION_LOG.md.
- Add an MIT licence unless lab-principles specifies another; tell me which.
- Update the CLAUDE.md pending items for burn severity and lidar.

STEP 1: NEW REGISTRY ENTRIES (test each endpoint; verified or failed; never
invent a URL; no large downloads yet)
- USGS Watershed Boundary Dataset (HUC12)
- NHDPlus HR (or 3DHP where released for Arizona)
- FSGeodata wilderness boundaries
- FSGeodata recreation sites and trails
- NAIP imagery via a public STAC
- NOAA Atlas 14 precipitation frequency (PFDS)
- Burn severity rasters: MTBS thematic severity mosaics and the FSGeodata RAVG
  raster gateway (/geodata/rastergateway/ravg/)

STEP 2: PROPOSE FOCUS AREAS, THEN STOP
Write provisional AOI polygons to config/aois/ as GeoJSON in EPSG:4326, each
with a short provenance note (source layer, feature IDs, method):
- madera_creek, pinery_creek, cave_creek: the WBD HUC12 unit(s) containing each
  named creek. List candidate HUC12 names and IDs; don't pick silently if more
  than one fits.
- cochise_stronghold_east, cochise_stronghold_west, riggs_lake: from Forest
  Service recreation site points (campgrounds, trailheads, day-use areas),
  buffered 1 km and dissolved. List the sites used.
- pusch_ridge: the Pusch Ridge Wilderness boundary.
Make one overview map of the seven AOIs with the forest boundaries and a table
of their areas. Then stop and wait for my review of the AOIs.

STEP 3: SITE DOSSIERS (after I approve the AOIs)
One script, scripts/10_site_dossier.R, run per AOI name, producing one page per
AOI (Quarto HTML if Quarto is installed, otherwise a PNG panel plus a short
markdown table), each with a .meta.json. Contents:
- Location map: AOI, forest boundary, roads or trails where available.
- Fire history: table of fires intersecting the AOI (name, year, area, source)
  from MTBS, RAVG and BAER, plus a severity map where BAER polygons or severity
  rasters exist.
- Vegetation cover: annual RAP cover time series (tree, shrub, perennial
  forbs and grasses, annual forbs and grasses, bare ground), full record,
  with fire years marked.
- Imagery: a recent low-cloud Sentinel-2 true-colour image, read by window from
  COGs, not downloaded whole.
- Lidar availability: USGS projects, acquisition years, tile count and total
  size in GB from the TNM products API. List only; download nothing.
- Data gaps: one short list of what is missing or uncertain for this AOI.
Keep the data footprint small: windowed reads and AOI subsets only. Report
total disk used under USFSAZ_DATA_DIR at the end.

Report back: the dossiers produced, anything that failed, and what you suggest
next.

---

## PI decisions after step 2 (verbatim)

AOI decisions:
1. cave_creek: use GNIS 00002586 (Chiricahua Mountains), HUC12 150400060202.
2. madera_creek: accept HUC12 150503010601 as is.
3. pinery_creek: upper unit only (150502010402).
4. cochise_stronghold_west: add COUNCIL ROCKS (65004); not SLAVIN TH. Council
   Rocks has rock art, so no site-level impact detail in public outputs there.
5. riggs_lake: add the boating and fishing sites within 230 m of the campground.
   Keep the interpretive sites out at the east stronghold.
6. pusch_ridge: accept; note the provisional boundary status in the dossier.

MTBS mosaics: retest the GeoServer once tomorrow. If it still fails, list the
pre-2012 fires in the seven AOIs that lack severity maps (expect Horseshoe Two,
2011) and stop; I'll decide whether to request them by email or use another
source.

jsonlite is approved. Add a "usable" field to registry entries, separate from
"verified" (endpoint responded).

Rebuild the AOIs, re-run the overview map, then go ahead with step 3.
