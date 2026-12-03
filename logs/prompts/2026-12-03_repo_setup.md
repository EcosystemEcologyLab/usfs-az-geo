# Repo setup prompt, 2026-12-03

Original setup prompt (verbatim), followed by the PI's decisions after the
Phase 1 report.

---

Set up a new lab repo, usfs-az-geo, for mapping and analysis of the Arizona
national forests (Coconino, Kaibab, Prescott, Tonto, Apache-Sitgreaves, Coronado).
Follow EcosystemEcologyLab/lab-principles throughout. Where its templates or
prompts/new_project_init.md conflict with anything below, the lab files win;
tell me where they differed.

PHASE 1: REPORT, THEN STOP
Before creating anything, report:
- gh auth status, and whether this account can create repos in EcosystemEcologyLab
- uname -m
- conda/mamba version, or that neither is installed
- df -h and anything mounted under /Volumes
- whether PDAL installs from conda-forge here (test in a throwaway environment,
  then remove it)
- R version, and whether lidR and rstac install
- Earth Engine authentication status (earthengine CLI or rgee); do not start a
  new sign-in
- the current lab-principles commit hash
Then stop and wait for my go-ahead and my choice of data location.

PHASE 2: SETUP (after my go-ahead)

Repo
- Create a private repo EcosystemEcologyLab/usfs-az-geo with gh and clone it to
  ~/Research/R/usfs-az-geo.
- Save this prompt as logs/prompts/2026-12-03_repo_setup.md.
- Run prompts/new_project_init.md as the first-run sequence.
- From lab-principles/templates copy CLAUDE_template.md to CLAUDE.md,
  SESSION_LOG_template.md to SESSION_LOG.md, the gitignore, and env.example.
  Record the lab-principles commit hash in CLAUDE.md.

Language
- R with renv is the default: terra, sf, lidR, rstac, rapr, yaml, httr2.
- Use Python only if lidar work needs PDAL (for example streaming 3DEP EPT data).
  If so, state the exception in CLAUDE.md, keep the Python part minimal, and pin
  it with a conda lock file.

Data
- Large data lives outside the repo at the location I choose after Phase 1, set
  in .env (from env.example) as USFSAZ_DATA_DIR, with raw/, interim/ and
  processed/ beneath it. .env is gitignored.
- Never commit data or credentials.

Project-specific pieces (added to whatever the lab template creates)
- config/forests.yaml: the six forests; fill identifiers from the downloaded
  data, never guess them.
- config/aois/README.md: planned focus sites Madera Creek, Pinery Creek, Cave
  Creek, Cochise Stronghold east and west, Riggs Lake, Pusch Ridge. GeoJSON later.
- registry/datasets.yaml: one entry per source with provider, endpoint, access
  method, licence, resolution, date range, last_checked and status. Fetch code
  reads endpoints from here.
- R/ fetch functions, one per source: fsgeodata, stac, lidar, rap, burnseverity.
  Cache by source and AOI under USFSAZ_DATA_DIR; skip if cached.
- Analysis CRS: NAD83 UTM zone 12N (EPSG:26912).

Registry entries to start (test each endpoint; set status to verified or failed;
never invent a URL)
- FSGeodata Clearinghouse, national forest boundaries: https://data.fs.usda.gov/geodata/
- USGS 3DEP lidar on AWS: https://registry.opendata.aws/usgs-lidar/
- USGS burn severity (MTBS, RAVG, BAER): https://burnseverity.cr.usgs.gov
- Rangeland Analysis Platform API: https://rangelands.app/support/71-api-documentation
- Sentinel-2 L2A via a public STAC (Microsoft Planetary Computer or Earth Search)

Outputs and logging
- Every output gets a .meta.json (lab format if lab-principles defines one).
- Log each session in SESSION_LOG.md, newest first, and commit after each entry.
- Commit and push directly to main.
- If something fails or is ambiguous, stop and report rather than working
  around it.

First working result
- Fetch national forest boundaries from FSGeodata, select the six Arizona
  forests, reproject to EPSG:26912 and save under USFSAZ_DATA_DIR/processed.
- Make one map of the six forests in outputs/maps with its .meta.json.
- Log, commit and push. Report what works, what failed, the registry status of
  each source, and what you suggest next.

---

## PI decisions after Phase 1 (verbatim)

1. Data location: use ~/Data/usfs-az-geo on the internal disk for now. No lidar
   point clouds until I add an external drive; flag it if free space drops
   below 40 GiB.
2. PDAL: skip it. Don't install Miniforge or Homebrew PDAL. Do lidar in R only
   (lidR with 3DEP LAZ tiles), so no Python exception and no lock file.
3. Data layout: yes to the data/ symlink fix. Use the lab's raw/, extracted/,
   processed/ and drop interim/.

On the other conflicts, the lab files win:
- Outputs and figures stay gitignored; maps are regenerated from code.
- Run unattended under the v2.0 model, with check_pipeline_config() as you
  proposed.
- Copy env.example to .env.example as you suggested.
- Approved new dependencies: terra, sf, lidR, rstac, rapr, yaml, httr2. Not rgee;
  Earth Engine is out of scope for now.
- Use the initialize-lab-repo skill (v2.0) rather than new_project_init.md,
  since it matches the current principles. Note the choice in SESSION_LOG.md.

Go ahead with Phase 2.
