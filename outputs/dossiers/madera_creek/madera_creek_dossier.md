# Site dossier: madera_creek

![dossier panel](madera_creek_dossier_panel.png)

- AOI: madera_creek.geojson (wbd_huc12), 60.42 km², 76% inside the national forest. Status: approved.
- Provenance: PI accepted 2026-12-03. NHDPlus HR has no flowline named "Madera Creek" in Arizona. This is the HUC12 that contains "Madera Canyon Wash" (GNIS 00037389), which is also the HUC12 at Madera Canyon (31.7128 N, 110.8813 W). About a quarter of it lies outside the forest, down the wash.
- Built 2026-12-04 00:43 UTC by scripts/10_site_dossier.R at commit 427ecf7.

## Fire history

_fire_acres is the whole fire, from the source attribute. km2_in_aoi uses the source perimeter, made valid for the area calculation only._

| source | fire | year | ignition | fire_acres | km2_in_aoi | pct_of_aoi | severity_map |
|---|---|---|---|---|---|---|---|
| MTBS | FLORIDA | 2005 | 2005-07-07 | 16349 | 7.94 | 13.1 | none |

## Lidar availability (USGS 3DEP via TNM Access; listed, nothing downloaded)

_Tiles whose bounding box intersects the AOI. year_in_project_name is parsed from the USGS project name; published is the TNM publication date._

| project | year_in_project_name | tiles | total_GB | published |
|---|---|---|---|---|
| Eastern_Pima_County_Lidar | not stated | 17 |  0.55 | 2023-04-22 |
| AZ_PimaCounty_2021_B21 | 2021 | 31 |  2.39 | 2023-03-24 |
| AZ_CochiseCounty_2020_B20 | 2020 | 65 | 26.35 | 2021-07-29 |
| AZ_BrawleyRillito_2018_D19 | 2018 |  6 |  0.14 | 2020-01-31 |

Total: 119 tiles, 29.43 GB.

## Vegetation cover (RAP v3, AOI mean, %)

| year | TRE | SHR | PFG | AFG | BGR |
|---|---|---|---|---|---|
| 1986 | 18.5 | 14.5 | 21.6 | 4.7 | 5.7 |
| 1990 | 20.7 | 11.8 | 27.2 | 4.2 | 6.1 |
| 1995 | 19.6 | 18.3 | 17.4 | 3.2 | 6 |
| 2000 | 16.9 | 14.4 | 30.7 | 4.9 | 5 |
| 2005 | 18.1 | 21.8 | 21 | 5.2 | 7.6 |
| 2010 | 16.2 | 22.4 | 28.4 | 5.6 | 4.7 |
| 2015 | 15.2 | 23.3 | 21.1 | 3.3 | 6.7 |
| 2020 | 21 | 23.2 | 16.5 | 3.8 | 6.1 |
| 2025 | 17.4 | 19.3 | 15.6 | 4.1 | 8.3 |

_Every fifth year shown; the full series is in the cached RAP response and plotted in the panel._

## Data gaps and caveats

- Roads: no road source is registered; the location map shows NFS trails only.
- No severity map for 1 MTBS fire(s): FLORIDA 2005. MTBS thematic mosaics are unavailable (registry mtbs_severity_mosaics: failed); RAVG covers 2012 onward and only fires it assessed.
- Lidar: tiles come from more than one project; the coverage and dates differ by project.
- 24% of the AOI lies outside the national forest boundary.
- There is no NHD feature named "Madera Creek"; the AOI is the Madera Canyon Wash HUC12 (PI accepted).
- BAER soil burn severity: none in the AOI (the BAER layers cover fires from 2024 onward).
- RAP is a modelled rangeland product (30 m); the cover values are model estimates and have not been validated here, especially for tree cover in forest.
- RAP licence and citation terms are not yet recorded in the registry.

## Data sources and attribution

- Sentinel-2: Contains modified Copernicus Sentinel data 2026 (Level-2A scene S2A_12SVA_20261126_0_L2A+S2A_12SWA_20261126_1_L2A, via Earth Search, Element 84).
- RAP: Rangeland Analysis Platform v3 vegetation cover (rangelands.app). Citation and licence terms are not yet recorded in the registry.
- MTBS: Monitoring Trends in Burn Severity burned area boundaries (USGS and USDA Forest Service), via USDA Forest Service FSGeodata; use constraint: acknowledge the information source.
- RAVG: USDA Forest Service Rapid Assessment of Vegetation Condition after Wildfire (GTAC); perimeters via FSGeodata. Searched; no records in this AOI.
- BAER: USDA Forest Service Burned Area Emergency Response assessment boundaries and soil burn severity, via FSGeodata. Searched; no records in this AOI.
- USGS: 3D Elevation Program (3DEP) lidar tile listing, via The National Map (TNM Access API).
- USGS: Watershed Boundary Dataset (WBD) HUC12 unit defining the AOI, via The National Map.
- USDA Forest Service (FSGeodata / EDW): administrative forest boundaries and National Forest System trails.

