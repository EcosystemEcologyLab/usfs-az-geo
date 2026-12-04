# Site dossier: cave_creek

![dossier panel](cave_creek_dossier_panel.png)

- AOI: cave_creek.geojson (wbd_huc12), 145.44 km², 83% inside the national forest. Status: approved.
- Provenance: PI decision 2026-12-03: Cave Creek GNIS 00002586 (Chiricahua Mountains, Coronado NF, 30.4 km), which lies wholly within HUC12 150400060202 "Cave Creek". Six other Arizona features named Cave Creek were not chosen (00002584, 00002585, 00002587, 00027376, 00027377, 00027378).
- Built 2026-12-04 00:44 UTC by scripts/10_site_dossier.R at commit 427ecf7.

## Fire history

_fire_acres is the whole fire, from the source attribute. km2_in_aoi uses the source perimeter, made valid for the area calculation only._

| source | fire | year | ignition | fire_acres | km2_in_aoi | pct_of_aoi | severity_map |
|---|---|---|---|---|---|---|---|
| MTBS | RATTLESNAKE | 1994 | 1994-06-28 |  25232 | 43.26 | 29.7 | none |
| MTBS | HORSESHOE | 2010 | 2010-05-26 |   3082 |  9.95 |  6.8 | none |
| MTBS | HORSESHOE 2 | 2011 | 2011-05-08 | 226042 | 82.87 | 57.0 | none |

## Lidar availability (USGS 3DEP via TNM Access; listed, nothing downloaded)

_Tiles whose bounding box intersects the AOI. year_in_project_name is parsed from the USGS project name; published is the TNM publication date._

| project | year_in_project_name | tiles | total_GB | published |
|---|---|---|---|---|
| AZ_CochiseCounty_2020_B20 | 2020 | 21 | 3.71 | 2021-10-30 |
| NM_SouthCentral_2018_D19 | 2018 | 98 | 8.71 | 2020-07-31 to 2020-08-04 |

Total: 119 tiles, 12.42 GB.

## Vegetation cover (RAP v3, AOI mean, %)

| year | TRE | SHR | PFG | AFG | BGR |
|---|---|---|---|---|---|
| 1986 | 28.3 | 12.8 | 14.9 | 2.9 | 7.7 |
| 1990 | 28.9 | 11.5 | 14.6 | 2.5 | 9.6 |
| 1995 | 23.4 | 20.2 | 13.8 | 3.1 | 10 |
| 2000 | 22.5 | 19.3 | 19.6 | 2.7 | 8.4 |
| 2005 | 25.4 | 19.2 | 16.7 | 1.9 | 9.2 |
| 2010 | 25.6 | 21.9 | 18.8 | 2.7 | 9.2 |
| 2015 | 20.4 | 20 | 18.3 | 2.9 | 10.1 |
| 2020 | 22.2 | 19.1 | 16.1 | 2.9 | 9 |
| 2025 | 20.3 | 17.9 | 16.9 | 1.8 | 10.4 |

_Every fifth year shown; the full series is in the cached RAP response and plotted in the panel._

## Data gaps and caveats

- Roads: no road source is registered; the location map shows NFS trails only.
- No severity map for 3 MTBS fire(s): RATTLESNAKE 1994; HORSESHOE 2010; HORSESHOE 2 2011. MTBS thematic mosaics are unavailable (registry mtbs_severity_mosaics: failed); RAVG covers 2012 onward and only fires it assessed.
- Lidar: tiles come from more than one project; the coverage and dates differ by project.
- 17% of the AOI lies outside the national forest boundary.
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

