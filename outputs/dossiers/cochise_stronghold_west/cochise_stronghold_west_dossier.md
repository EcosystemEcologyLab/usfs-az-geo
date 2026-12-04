# Site dossier: cochise_stronghold_west

![dossier panel](cochise_stronghold_west_dossier_panel.png)

- AOI: cochise_stronghold_west.geojson (recsite_buffer), 6.28 km², 100% inside the national forest. Status: approved.
- Provenance: Recreation-site AOI (1 km buffers); see config/aois/aoi_definitions.yaml.
- Built 2026-12-04 00:44 UTC by scripts/10_site_dossier.R at commit 427ecf7.

## Fire history

_Fires are listed for the AOI as a whole. Burned area within the AOI is withheld because the AOI includes a culturally sensitive site (PI, 2026-12-03)._

| source | fire | year | ignition | fire_acres | severity_map |
|---|---|---|---|---|---|
| MTBS | KNOB HILL | 2018 | 2018-02-10 | 2932 | none |

## Lidar availability (USGS 3DEP via TNM Access; listed, nothing downloaded)

_Tiles whose bounding box intersects the AOI. year_in_project_name is parsed from the USGS project name; published is the TNM publication date._

| project | year_in_project_name | tiles | total_GB | published |
|---|---|---|---|---|
| AZ_CochiseCounty_2020_B20 | 2020 | 15 | 3.56 | 2021-10-30 |
| CA_AZ_FEMA_R9_Lidar_2017_D18 | 2017 |  3 | 0.08 | 2021-02-12 |

Total: 18 tiles, 3.64 GB.

## Vegetation cover (RAP v3, AOI mean, %)

| year | TRE | SHR | PFG | AFG | BGR |
|---|---|---|---|---|---|
| 1986 | 12.5 | 13.3 | 17 | 5.2 | 9.6 |
| 1990 | 15.4 | 10.6 | 17.4 | 2.8 | 14 |
| 1995 | 13.2 | 20.1 | 16 | 3.1 | 7.9 |
| 2000 | 10.8 | 20 | 17.9 | 3.9 | 8.6 |
| 2005 | 11.1 | 22.7 | 15.7 | 2.5 | 10.3 |
| 2010 | 9.4 | 22.4 | 21.7 | 5.3 | 9.3 |
| 2015 | 13 | 19.7 | 18 | 2.8 | 8.6 |
| 2020 | 14.7 | 21.5 | 14.1 | 2.6 | 9.7 |
| 2025 | 14.7 | 19.8 | 14.2 | 1.6 | 9.4 |

_Every fifth year shown; the full series is in the cached RAP response and plotted in the panel._

## Data gaps and caveats

- Roads: no road source is registered; the location map shows NFS trails only.
- No severity map for 1 MTBS fire(s): KNOB HILL 2018. MTBS thematic mosaics are unavailable (registry mtbs_severity_mosaics: failed); RAVG covers 2012 onward and only fires it assessed.
- Lidar: tiles come from more than one project; the coverage and dates differ by project.
- This AOI includes a culturally sensitive site. Site-level detail is withheld (PI, 2026-12-03); fires are listed for the AOI as a whole.
- BAER soil burn severity: none in the AOI (the BAER layers cover fires from 2024 onward).
- RAP is a modelled rangeland product (30 m); the cover values are model estimates and have not been validated here, especially for tree cover in forest.
- RAP licence and citation terms are not yet recorded in the registry.

## Data sources and attribution

- Sentinel-2: Contains modified Copernicus Sentinel data 2026 (Level-2A scene S2A_12SWA_20261126_1_L2A, via Earth Search, Element 84).
- RAP: Rangeland Analysis Platform v3 vegetation cover (rangelands.app). Citation and licence terms are not yet recorded in the registry.
- MTBS: Monitoring Trends in Burn Severity burned area boundaries (USGS and USDA Forest Service), via USDA Forest Service FSGeodata; use constraint: acknowledge the information source.
- RAVG: USDA Forest Service Rapid Assessment of Vegetation Condition after Wildfire (GTAC); perimeters via FSGeodata. Searched; no records in this AOI.
- BAER: USDA Forest Service Burned Area Emergency Response assessment boundaries and soil burn severity, via FSGeodata. Searched; no records in this AOI.
- USGS: 3D Elevation Program (3DEP) lidar tile listing, via The National Map (TNM Access API).
- USDA Forest Service (FSGeodata / EDW): administrative forest boundaries and National Forest System trails.
- USDA Forest Service: recreation sites (Rec_Infra_RecSite) defining the AOI.

