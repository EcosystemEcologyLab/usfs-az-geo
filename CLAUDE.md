# CLAUDE.md, project rules for usfs-az-geo

## Lab principles source

This project inherits, and does not override, the lab principles at the versions
recorded here. These files are the governing rules. This CLAUDE.md adds only
project-specific operational detail and never restates them.

- SCIENCE_PRINCIPLES.md, version 2.0, at commit e5d50956c1fa40d3681e4f518066544404a1a642
- SCIENCE_PRINCIPLES_PIPELINES.md, version 1.0 (as stated in that file), at the same commit
  e5d50956c1fa40d3681e4f518066544404a1a642
- Source: https://github.com/EcosystemEcologyLab/lab-principles (branch main),
  adopted 2026-12-03 through the initialize-lab-repo skill (v2.0)

Record the commit hash as it was at adoption. A published result must be
traceable to the exact version of the standards that governed it.

## Project context and stakes

Mapping and analysis of the six Arizona national forests: Apache-Sitgreaves,
Coconino, Coronado, Kaibab, Prescott and Tonto. The planned focus sites are
listed in config/aois/README.md. The pipeline fetches public geospatial data
(forest boundaries, Sentinel-2, RAP, burn severity, and later 3DEP lidar),
caches it by source and AOI, and produces maps and analyses in a single
analysis CRS.

<FILL: who uses the outputs, and the cost of an error. State whether a false
negative or a false positive is the more harmful failure, since that sets the
conservative default.>

- PI: David J. P. Moore
- Collaborators: <FILL>
- Repository: https://github.com/EcosystemEcologyLab/usfs-az-geo (public since 2026-12-03, PI decision)

## Language, packages, and environment

- R only in pipeline scripts. No Python or shell in the pipeline itself.
  (PI decision 2026-12-03: PDAL is skipped, lidar is R only with lidR, so
  there is no Python exception.)
- CRAN packages only, declared in DESCRIPTION and locked in renv.lock
  (renv snapshot.type "explicit"). No GitHub-only or Bioconductor packages
  without explicit discussion.
- Approved direct dependencies (PI, 2026-12-03): terra, sf, lidR, rstac, rapr,
  yaml, httr2, and jsonlite (approved 2026-12-03, used for .meta.json and API
  bodies). rgee and Earth Engine are out of scope.
- Registry entries carry `usable` (yes, partial or no) separately from
  `status` (verified or failed, which means only that the endpoint
  responded). PI, 2026-12-03.
- On macOS, .Rprofile sets `options(pkgType = "binary")` so renv installs CRAN
  binaries. Without it, renv tried to build sf from source, which fails
  because there is no system GDAL.
- Tidyverse style: native pipe (|>), snake_case, no library() calls inside
  functions.

Environment variables (credentials come from the environment only, never from
files in the repo):

| Variable | Purpose | Set where |
|----------|---------|-----------|
| USFSAZ_DATA_DIR | Absolute path of the external data store that holds raw/, extracted/ and processed/. On setanta: ~/Data/usfs-az-geo (internal disk). Code does not read files through it; check_pipeline_config() uses it to check that the data/ symlinks resolve to it. | .env (gitignored; template in .env.example) |

No source registered so far needs credentials.

## Paths and execution

- Relative paths only. Every script is independently runnable from the project
  root, for example `Rscript scripts/01_fetch_forest_boundaries.R`.
- Scripts communicate only through files in the project's data and output
  directories, never through a shared R session or global state.
- Every script sources R/pipeline_config.R, starts an on-disk run log in
  logs/run/, calls check_pipeline_config(), and fails with a clear stop()
  message if a required input is missing.
- Data layout: data/raw, data/extracted and data/processed are symlinks into
  $USFSAZ_DATA_DIR (raw/, extracted/, processed/), so large data lives outside
  the repo while code keeps relative paths. data/snapshots and data/overrides
  are real, tracked directories in the repo. A new machine needs the three
  symlinks, a .env, and `git config core.hooksPath .githooks`.
- Caching: fetch functions in R/fetch_<source>.R write to
  data/raw/<source>/<aoi_id>/ and skip the fetch if the cached file exists.
  `national` and `arizona_forests` are reserved aoi_ids.
- Fetch code reads every endpoint from registry/datasets.yaml and never
  hardcodes a URL. registry_get() refuses a source whose status is not
  "verified".
- Analysis CRS: NAD83 / UTM zone 12N, EPSG:26912 (config/project.yaml).
- Scripts, in run order:
  1. scripts/01_fetch_forest_boundaries.R: FSGeodata boundaries, then the six
     forests (config/forests.yaml), reprojected to EPSG:26912 and written to
     data/processed/fsgeodata/arizona_forests/
  2. scripts/02_map_forests.R: map at outputs/maps/az_national_forests.png
     (needs the output of 01)
  3. scripts/03_fetch_burnseverity.R: the six MTBS, RAVG and BAER datasets
     from FSGeodata, subset to features intersecting the six forests
     (unclipped, source CRS), written to
     data/extracted/burnseverity/arizona_forests/ (needs the output of 01)
  4. scripts/04_define_aois.R: builds the focus-site AOIs from
     config/aois/aoi_definitions.yaml and writes config/aois/<aoi_id>.geojson
     (EPSG:4326, tracked) with .meta.json. Unresolved AOIs are not built;
     candidates go to outputs/aois/. ArcGIS REST queries go through
     fetch_arcgis_layer() in R/fetch_arcgis.R. (Needs the output of 01.)
  5. scripts/05_map_aois.R: outputs/maps/focus_aois_overview.png and
     outputs/aois/aoi_areas.csv (needs the outputs of 01 and 04)
  6. scripts/10_site_dossier.R <aoi_id>: one dossier per approved AOI in
     outputs/dossiers/<aoi_id>/ (a PNG panel and a markdown page, each with
     .meta.json; Quarto is not installed). Settings in config/dossier.yaml.
     Windowed raster reads (Sentinel-2 TCI, RAVG mosaics) and listings only
     (TNM lidar). An AOI with sensitive_site_cn gets no site markers or names
     and no burned area within the AOI. (Needs the outputs of 01, 03 and 04.)
- Recreation sites: select by site_cn. site_id is not unique nationally.

## Hard rules for this project

- Permitted data sources: the sources in registry/datasets.yaml with status
  "verified". Add a source by testing its endpoint and adding a registry
  entry first. Never invent a URL.
- Forbidden data sources: <FILL>. Google Earth Engine is out of scope
  (PI, 2026-12-03).
- Tracked directories: R/, scripts/, config/ (forests.yaml, project.yaml,
  aois/, dossier.yaml), registry/, data/snapshots/, data/overrides/,
  logs/prompts/, .githooks/, and the lightweight products in outputs/ and
  figures/ (next item).
- **PROJECT EXCEPTION to the lab default (PI, 2026-12-04): lightweight
  products are committed.** The lab default gitignores outputs/ and figures/.
  In this project, files there with extension .png, .pdf, .md, .csv or
  .meta.json are committed and pushed. Everything else there stays ignored,
  including outputs/session_info.txt (which every .meta.json references).
  Limits are in config/project.yaml: no committed file over 5 MB
  (max_file_mb), and any commit adding more than 25 MB (flag_commit_mb) is
  flagged to the PI. The limits are enforced by .githooks/pre-commit, written
  in R. It also blocks data, rasters, geopackages, point clouds, credentials
  and other file types under outputs/ and figures/. Install it once per clone
  with `git config core.hooksPath .githooks`. check_pipeline_config() warns
  if the hook is not installed, and fails if a tracked file breaks the
  limits.
- Never committed, even if small: raw, extracted or processed data, rasters
  (.tif; derived rasters such as DEMs stay in the data store), point clouds,
  geopackages, credentials.
- Committed dossiers must name their data sources (Sentinel-2/Copernicus,
  RAP, RAVG, MTBS, USGS, Forest Service). NAIP's STAC licence field reads
  "proprietary": flag it to the PI before any NAIP-derived product is
  committed.
- Sensitive sites (config/aois/aoi_definitions.yaml sensitive_site_cn): before
  every push, check that nothing committed gives site-level impact detail.
- Gitignored: all of data/ except data/snapshots/ and data/overrides/;
  everything under outputs/ and figures/ except the product types above;
  logs/run/, renv/library/.
- Forest identifiers in config/forests.yaml are copied from the downloaded
  data. Script 01 stops if the source no longer matches them.
- No lidar point clouds until the PI adds an external drive. This is enforced
  by `allow_point_clouds: false` in config/project.yaml.
- check_pipeline_config() warns when free space on the data volume drops
  below `min_free_gib` (40 GiB, config/project.yaml). Report the warning to
  the PI.
- Commit and push directly to main.

(The universal constraints, no hardcoded paths or credentials, never commit data
or credentials or large binaries, live in SCIENCE_PRINCIPLES.md and are not
restated here.)

## Session journal (SESSION_LOG.md)

This project keeps a human-readable session journal at SESSION_LOG.md in the repo
root. It is the committed, durable record of what each session accomplished, and
it is distinct from the on-disk run log (see SCIENCE_PRINCIPLES.md for the run
log).

Convention:

- Every substantive task appends a dated entry, including read-and-report tasks.
- Entries are in reverse chronological order, newest at the top.
- Each entry header is `## YYYY-MM-DD HH:MM UTC — <short title>`. Use UTC, and
  include the time, not just the date, because there are often several sessions
  in a day.
- Write the entry as work completes, not only at the very end, so a dropped
  connection or a usage cap loses at most the last increment.
- Commit and push the entry before the session ends or hands back. An entry that
  exists only in the working tree, or only locally, is treated as lost. The
  committed, pushed SESSION_LOG is the durable channel out of the tool; terminal
  scrollback is not recoverable.
- Log Claude's structured outputs (reports, audits, investigation summaries),
  not the prompts or the back-and-forth.

Prompts that set up or redirect the project are kept verbatim in
logs/prompts/ (for example logs/prompts/2026-12-03_repo_setup.md).

## Output metadata and reproducibility

Every output carries a companion `<name>.meta.json` written by write_meta() in
R/pipeline_config.R, with the fields required by
SCIENCE_PRINCIPLES_PIPELINES.md. Project-specific additions:

- `output_file`, and where relevant `crs` and `n_features`.
- `source_registry_entry` and `source_last_checked` point back to
  registry/datasets.yaml.
- `source_snapshot` points to the tracked manifest in data/snapshots/
  (URL, bytes, md5 and file time of the cached download). For example,
  data/snapshots/fsgeodata_admin_forest.json.
- `pipeline_version` is the short commit hash, suffixed `-dirty` if tracked
  files had uncommitted changes at run time. Outputs meant for use should be
  produced from a clean tree.

## Data use and citation

- FSGeodata (USDA Forest Service): no access constraints; Forest Service
  no-warranty disclaimer (FGDC metadata useconst). No named licence.
- USGS 3DEP lidar: US Government Public Domain.
- Sentinel-2 L2A: Copernicus Sentinel data terms (collection licence link in
  the registry). Read that notice for the required attribution wording
  before publishing.
- MTBS, RAVG and BAER on FSGeodata: FGDC metadata gives no access
  constraints. MTBS and RAVG: "no restrictions on use, except for reasonable
  and proper acknowledgement of information sources". BAER: Forest Service
  no-warranty disclaimer. No named licence (registry burnseverity$licence).
- RAP: <FILL: citation and terms. They did not appear on the pages checked
  2026-12-03.>

## Known pending items

- Project stakes and error asymmetry (Project context): <FILL>.
- Collaborators and forbidden data sources: <FILL>.
- Burn severity: access is resolved. The six MTBS, RAVG and BAER vector
  datasets come from FSGeodata (PI, 2026-12-03), and fetch_burnseverity()
  and scripts/03 run them on arizona_forests. Still open: (1) a source for
  MTBS and RAVG severity rasters, if needed (none is registered; the
  FSGeodata RAVG raster gateway is unchecked); (2) repairing invalid source
  geometries before any area calculation (20,169 of 675,020 in BAER soil
  burn severity).
- 3DEP lidar: the planned endpoint is the TNM Access API
  (registry lidar_3dep$endpoints$tnm_products_api). It lists LAZ tiles that
  download over HTTPS without credentials and that lidR reads without PDAL
  (tested 2026-12-03 with a HEAD request only). No point cloud downloads
  until the PI attaches the external drive; config/project.yaml
  `allow_point_clouds: false` enforces this, and fetch_lidar() is not yet
  implemented. Tiles are about 0.2 to 0.27 GB each, so fetch_lidar() must
  total sizeInBytes and check it against free space before downloading. The
  AWS EPT bucket (needs PDAL) and the raw LAZ bucket (Requester Pays) are
  not planned for use.
- Whether to clip the Coronado (and any other forest) to the Arizona state
  line. Administrative boundaries are currently used unclipped.
- AOI GeoJSON for the seven planned focus sites (config/aois/README.md).
- Exclusion and unknown logs (SCIENCE_PRINCIPLES_PIPELINES.md) are not yet
  written, because no script applies QC yet. Add them with the first QC step.
- RAP citation terms (burn severity terms are recorded above).
- Repository licence: MIT (LICENSE.md), added 2026-12-03 at the PI's
  request. lab-principles names no licence, and MIT matches the other lab
  repos. It covers this repository's code and text. Downloaded data stay
  under their sources' terms (Data use and citation, above).
