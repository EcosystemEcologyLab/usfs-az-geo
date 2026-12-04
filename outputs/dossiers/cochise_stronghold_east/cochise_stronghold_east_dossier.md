# Site dossier: cochise_stronghold_east

![dossier panel](cochise_stronghold_east_dossier_panel.png)

- AOI: cochise_stronghold_east.geojson (recsite_buffer), 5.90 km², 100% inside the national forest. Status: approved.
- Provenance: PI accepted 2026-12-03. COCHISE STRONGHOLD (campground, 65000), COCHISE STRONGHOLD TH (trailhead, 65059) and COCHISE EQUESTRIAN TH (trailhead, 65042), Coronado NF, east Dragoon Mountains. The interpretive sites (65057, 65058, 65051, 65052) stay out (PI).
- Built 2026-12-04 00:44 UTC by scripts/10_site_dossier.R at commit 427ecf7.

## Fire history

_fire_acres is the whole fire, from the source attribute. km2_in_aoi uses the source perimeter, made valid for the area calculation only._

_None._

## Lidar availability (USGS 3DEP via TNM Access; listed, nothing downloaded)

_Tiles whose bounding box intersects the AOI. year_in_project_name is parsed from the USGS project name; published is the TNM publication date._

| project | year_in_project_name | tiles | total_GB | published |
|---|---|---|---|---|
| AZ_CochiseCounty_2020_B20 | 2020 | 14 | 3.81 | 2021-10-30 |

Total: 14 tiles, 3.81 GB.

## Vegetation cover (RAP v3, AOI mean, %)

| year | TRE | SHR | PFG | AFG | BGR |
|---|---|---|---|---|---|
| 1986 | 15.3 | 11.4 | 10 | 3.1 | 7.7 |
| 1990 | 17.8 | 9.3 | 10.6 | 4.3 | 15.5 |
| 1995 | 16.3 | 17.6 | 8.4 | 2.5 | 9 |
| 2000 | 14.1 | 19.4 | 13.5 | 3.3 | 8.3 |
| 2005 | 14.2 | 20.9 | 10.5 | 1.9 | 11.4 |
| 2010 | 12.4 | 23.4 | 16.3 | 3.2 | 10.1 |
| 2015 | 16.2 | 18.9 | 13.3 | 2.1 | 8.6 |
| 2020 | 16.8 | 19.5 | 10 | 2.2 | 9 |
| 2025 | 17.1 | 15.7 | 10.2 | 1.7 | 9.4 |

_Every fifth year shown; the full series is in the cached RAP response and plotted in the panel._

## Data gaps and caveats

- Roads: no road source is registered; the location map shows NFS trails only.
- BAER soil burn severity: none in the AOI (the BAER layers cover fires from 2024 onward).
- RAP is a modelled rangeland product (30 m); the cover values are model estimates and have not been validated here, especially for tree cover in forest.
- RAP licence and citation terms are not yet recorded in the registry.

## Data sources and attribution

- Sentinel-2: Contains modified Copernicus Sentinel data 2026 (Level-2A scene S2A_12SWA_20261126_1_L2A, via Earth Search, Element 84).
- RAP: Rangeland Analysis Platform v3 vegetation cover (rangelands.app). Citation and licence terms are not yet recorded in the registry.
- MTBS: Monitoring Trends in Burn Severity burned area boundaries (USGS and USDA Forest Service), via USDA Forest Service FSGeodata; use constraint: acknowledge the information source. Searched; no records in this AOI.
- RAVG: USDA Forest Service Rapid Assessment of Vegetation Condition after Wildfire (GTAC); perimeters via FSGeodata. Searched; no records in this AOI.
- BAER: USDA Forest Service Burned Area Emergency Response assessment boundaries and soil burn severity, via FSGeodata. Searched; no records in this AOI.
- USGS: 3D Elevation Program (3DEP) lidar tile listing, via The National Map (TNM Access API).
- USDA Forest Service (FSGeodata / EDW): administrative forest boundaries and National Forest System trails.
- USDA Forest Service: recreation sites (Rec_Infra_RecSite) defining the AOI.

