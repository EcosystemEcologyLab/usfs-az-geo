# Site dossier: pinery_creek

![dossier panel](pinery_creek_dossier_panel.png)

- AOI: pinery_creek.geojson (wbd_huc12), 61.83 km², 72% inside the national forest. Status: approved.
- Provenance: PI decision 2026-12-03: upper unit only, HUC12 150502010402 "Upper Pinery Creek", which holds 24.2 km of Pinery Creek (GNIS 00009501, west Chiricahua Mountains). The lower unit (150502010404) was dropped because it is mostly off-forest.
- Built 2026-12-04 00:44 UTC by scripts/10_site_dossier.R at commit 427ecf7.

## Fire history

_fire_acres is the whole fire, from the source attribute. km2_in_aoi uses the source perimeter, made valid for the area calculation only._

| source | fire | year | ignition | fire_acres | km2_in_aoi | pct_of_aoi | severity_map |
|---|---|---|---|---|---|---|---|
| MTBS | HORSESHOE 2 | 2011 | 2011-05-08 | 226042 | 54.83 | 88.7 | none |
| MTBS | PINERY | 2018 | 2018-05-12 |   1473 |  5.34 |  8.6 | none |

## Lidar availability (USGS 3DEP via TNM Access; listed, nothing downloaded)

_Tiles whose bounding box intersects the AOI. year_in_project_name is parsed from the USGS project name; published is the TNM publication date._

| project | year_in_project_name | tiles | total_GB | published |
|---|---|---|---|---|
| AZ_CochiseCounty_2020_B20 | 2020 | 97 | 25.38 | 2021-10-30 |
| NM_SouthCentral_2018_D19 | 2018 | 11 |  0.72 | 2020-07-31 |

Total: 108 tiles, 26.10 GB.

## Vegetation cover (RAP v3, AOI mean, %)

| year | TRE | SHR | PFG | AFG | BGR |
|---|---|---|---|---|---|
| 1986 | 28.6 | 15.3 | 19.4 | 2.3 | 4.2 |
| 1990 | 26.8 | 17.2 | 15.3 | 3.5 | 6.5 |
| 1995 | 35 | 17.2 | 21.2 | 2.6 | 3.8 |
| 2000 | 33.4 | 15.6 | 23 | 3.3 | 4.5 |
| 2005 | 34.4 | 17.4 | 20.2 | 2.2 | 5.8 |
| 2010 | 34.4 | 19.5 | 22.8 | 3 | 3.6 |
| 2015 | 15 | 20 | 24.3 | 3.4 | 8.3 |
| 2020 | 20.4 | 19.3 | 18.7 | 2.8 | 7.4 |
| 2025 | 19.4 | 17.6 | 20.2 | 2.8 | 6.9 |

_Every fifth year shown; the full series is in the cached RAP response and plotted in the panel._

## Data gaps and caveats

- Roads: no road source is registered; the location map shows NFS trails only.
- No severity map for 2 MTBS fire(s): HORSESHOE 2 2011; PINERY 2018. MTBS thematic mosaics are unavailable (registry mtbs_severity_mosaics: failed); RAVG covers 2012 onward and only fires it assessed.
- Lidar: tiles come from more than one project; the coverage and dates differ by project.
- 28% of the AOI lies outside the national forest boundary.
- BAER soil burn severity: none in the AOI (the BAER layers cover fires from 2024 onward).
- RAP is a modelled rangeland product (30 m); the cover values are model estimates and have not been validated here, especially for tree cover in forest.
- RAP licence and citation terms are not yet recorded in the registry.

## Data sources and attribution

- Sentinel-2: Contains modified Copernicus Sentinel data 2026 (Level-2A scene S2B_12SXA_20261126_0_L2A, via Earth Search, Element 84).
- RAP: Rangeland Analysis Platform v3 vegetation cover (rangelands.app). Citation and licence terms are not yet recorded in the registry.
- MTBS: Monitoring Trends in Burn Severity burned area boundaries (USGS and USDA Forest Service), via USDA Forest Service FSGeodata; use constraint: acknowledge the information source.
- RAVG: USDA Forest Service Rapid Assessment of Vegetation Condition after Wildfire (GTAC); perimeters via FSGeodata. Searched; no records in this AOI.
- BAER: USDA Forest Service Burned Area Emergency Response assessment boundaries and soil burn severity, via FSGeodata. Searched; no records in this AOI.
- USGS: 3D Elevation Program (3DEP) lidar tile listing, via The National Map (TNM Access API).
- USGS: Watershed Boundary Dataset (WBD) HUC12 unit defining the AOI, via The National Map.
- USDA Forest Service (FSGeodata / EDW): administrative forest boundaries and National Forest System trails.

