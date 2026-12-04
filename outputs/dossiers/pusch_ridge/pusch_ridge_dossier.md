# Site dossier: pusch_ridge

![dossier panel](pusch_ridge_dossier_panel.png)

- AOI: pusch_ridge.geojson (wilderness), 230.38 km², 100% inside the national forest. Status: approved.
- Provenance: PI accepted 2026-12-03. Pusch Ridge Wilderness (WID 477, GIS_ACRES 56,973). The Forest Service BOUNDARYSTATUS is "Provisional, Subject to Change"; the dossier must say so.
- Built 2026-12-04 00:45 UTC by scripts/10_site_dossier.R at commit 427ecf7.

## Fire history

_fire_acres is the whole fire, from the source attribute. km2_in_aoi uses the source perimeter, made valid for the area calculation only._

| source | fire | year | ignition | fire_acres | km2_in_aoi | pct_of_aoi | severity_map |
|---|---|---|---|---|---|---|---|
| MTBS | RESEARCH WELL | 1987 | 1987-06-14 |   1200 |   4.85 |  2.1 | none |
| MTBS | BUSTER | 1990 | 1990-05-24 |   1473 |   5.96 |  2.6 | none |
| MTBS | STATE PARK | 1992 | 1992-06-20 |   2002 |   2.88 |  1.2 | none |
| MTBS | SHOVEL | 1995 | 1995-07-15 |   1222 |   0.57 |  0.2 | none |
| MTBS | ASPEN | 2003 | 2003-06-17 |  79639 | 145.47 | 63.1 | none |
| MTBS | BIGHORN | 2020 | 2020-06-06 | 126035 | 144.97 | 62.9 | none |
| RAVG | BIGHORN | 2020 |  | 125954 | 145.78 | 63.3 | RAVG CBI4 2020 |

## Lidar availability (USGS 3DEP via TNM Access; listed, nothing downloaded)

_Tiles whose bounding box intersects the AOI. year_in_project_name is parsed from the USGS project name; published is the TNM publication date._

| project | year_in_project_name | tiles | total_GB | published |
|---|---|---|---|---|
| Eastern_Pima_County_Lidar | not stated |  49 |  2.14 | 2023-04-22 |
| AZ_PimaCounty_2021_B21 | 2021 | 280 | 62.18 | 2023-03-24 |
| AZ_BrawleyRillito_2018_D19 | 2018 | 242 |  8.37 | 2020-01-31 |
| AZ_TUCSON_2011 | 2011 |   8 |  2.19 | 2014-09-23 |

Total: 579 tiles, 74.88 GB.

## Vegetation cover (RAP v3, AOI mean, %)

| year | TRE | SHR | PFG | AFG | BGR |
|---|---|---|---|---|---|
| 1986 | 17.8 | 12.1 | 12.5 | 4.6 | 6.2 |
| 1990 | 16.8 | 14.4 | 20.3 | 3.9 | 11.2 |
| 1995 | 17.2 | 14.8 | 11.4 | 4.1 | 5.6 |
| 2000 | 18.7 | 16.1 | 15.6 | 3.3 | 6.5 |
| 2005 | 9.2 | 22.1 | 18.8 | 5.9 | 10.6 |
| 2010 | 12.2 | 23.9 | 18 | 5.3 | 8.9 |
| 2015 | 14.4 | 18.7 | 13.3 | 3.5 | 8.8 |
| 2020 | 13.7 | 18.9 | 9.7 | 5.4 | 12.4 |
| 2025 | 12.9 | 18 | 12.2 | 3.6 | 9.9 |

_Every fifth year shown; the full series is in the cached RAP response and plotted in the panel._

## Data gaps and caveats

- Roads: no road source is registered; the location map shows NFS trails only.
- No severity map for 5 MTBS fire(s): RESEARCH WELL 1987; BUSTER 1990; STATE PARK 1992; SHOVEL 1995; ASPEN 2003. MTBS thematic mosaics are unavailable (registry mtbs_severity_mosaics: failed); RAVG covers 2012 onward and only fires it assessed.
- Lidar: tiles come from more than one project; the coverage and dates differ by project.
- The Forest Service lists the Pusch Ridge Wilderness boundary as "Provisional, Subject to Change".
- BAER soil burn severity: none in the AOI (the BAER layers cover fires from 2024 onward).
- RAP is a modelled rangeland product (30 m); the cover values are model estimates and have not been validated here, especially for tree cover in forest.
- RAP licence and citation terms are not yet recorded in the registry.

## Data sources and attribution

- Sentinel-2: Contains modified Copernicus Sentinel data 2026 (Level-2A scene S2A_12SWA_20261126_1_L2A, via Earth Search, Element 84).
- RAP: Rangeland Analysis Platform v3 vegetation cover (rangelands.app). Citation and licence terms are not yet recorded in the registry.
- MTBS: Monitoring Trends in Burn Severity burned area boundaries (USGS and USDA Forest Service), via USDA Forest Service FSGeodata; use constraint: acknowledge the information source.
- RAVG: USDA Forest Service Rapid Assessment of Vegetation Condition after Wildfire (GTAC); perimeters via FSGeodata, CBI-4 national mosaic(s) 2020 via the FSGeodata Raster Gateway.
- BAER: USDA Forest Service Burned Area Emergency Response assessment boundaries and soil burn severity, via FSGeodata. Searched; no records in this AOI.
- USGS: 3D Elevation Program (3DEP) lidar tile listing, via The National Map (TNM Access API).
- USDA Forest Service (FSGeodata / EDW): administrative forest boundaries and National Forest System trails.
- USDA Forest Service: National Wilderness Areas boundary defining the AOI.

