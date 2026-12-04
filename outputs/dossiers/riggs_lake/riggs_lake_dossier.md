# Site dossier: riggs_lake

![dossier panel](riggs_lake_dossier_panel.png)

- AOI: riggs_lake.geojson (recsite_buffer), 3.60 km², 100% inside the national forest. Status: approved.
- Provenance: PI decision 2026-12-03: RIGGS FLAT (campground, 05169), plus RIGGS LAKE (boating site, 68053; 228 m away) and RIGGS FLAT (fishing site, 05167; 181 m away). Coronado NF, Pinaleno Mountains. site_id 68053 also names an unrelated site about 1,600 km away; site_cn 987215010602 is the Arizona record.
- Built 2026-12-04 00:44 UTC by scripts/10_site_dossier.R at commit 427ecf7.

## Fire history

_fire_acres is the whole fire, from the source attribute. km2_in_aoi uses the source perimeter, made valid for the area calculation only._

| source | fire | year | ignition | fire_acres | km2_in_aoi | pct_of_aoi | severity_map |
|---|---|---|---|---|---|---|---|
| MTBS | CLARK PEAK | 1996 | 1996-04-24 |  5791 | 1.14 | 31.7 | none |
| MTBS | NUTALL COMPLEX (NUTALL) | 2004 | 2004-06-26 | 31862 | 0.62 | 17.3 | none |
| MTBS | FRYE | 2017 | 2017-06-07 | 54178 | 2.04 | 56.6 | none |
| RAVG | FRYE | 2017 |  | 51690 | 1.99 | 55.2 | RAVG CBI4 2017 |

## Lidar availability (USGS 3DEP via TNM Access; listed, nothing downloaded)

_Tiles whose bounding box intersects the AOI. year_in_project_name is parsed from the USGS project name; published is the TNM publication date._

| project | year_in_project_name | tiles | total_GB | published |
|---|---|---|---|---|
| AZ_USFSR3_D23 | not stated | 10 | 3.59 | 2026-04-16 |
| AZ_VerdeKaibab_2018_B18 | 2018 | 10 | 4.73 | 2019-09-09 |
| AZ_Fredonia_Safford_LiDAR_2016_D16 | 2016 |  6 | 0.20 | 2022-08-14 |

Total: 26 tiles, 8.52 GB.

## Vegetation cover (RAP v3, AOI mean, %)

| year | TRE | SHR | PFG | AFG | BGR |
|---|---|---|---|---|---|
| 1986 | 45.5 | 14.4 | 11.7 | 1.6 | 2.4 |
| 1990 | 43.4 | 10.7 | 14.9 | 0.5 | 1.3 |
| 1995 | 59.8 | 8.3 | 14 | 1.7 | 1.2 |
| 2000 | 49.9 | 10.6 | 15.9 | 1.4 | 2.1 |
| 2005 | 48 | 13.2 | 13.1 | 1.2 | 3.4 |
| 2010 | 47.5 | 16.8 | 15.4 | 1.2 | 2.6 |
| 2015 | 43.3 | 11.3 | 12.7 | 1.4 | 2.1 |
| 2020 | 39.6 | 11.4 | 13.8 | 2 | 4 |
| 2025 | 36.9 | 11.1 | 15.3 | 1 | 4.5 |

_Every fifth year shown; the full series is in the cached RAP response and plotted in the panel._

## Data gaps and caveats

- Roads: no road source is registered; the location map shows NFS trails only.
- No severity map for 2 MTBS fire(s): CLARK PEAK 1996; NUTALL COMPLEX (NUTALL) 2004. MTBS thematic mosaics are unavailable (registry mtbs_severity_mosaics: failed); RAVG covers 2012 onward and only fires it assessed.
- Lidar: tiles come from more than one project; the coverage and dates differ by project.
- BAER soil burn severity: none in the AOI (the BAER layers cover fires from 2024 onward).
- RAP is a modelled rangeland product (30 m); the cover values are model estimates and have not been validated here, especially for tree cover in forest.
- RAP licence and citation terms are not yet recorded in the registry.

## Data sources and attribution

- Sentinel-2: Contains modified Copernicus Sentinel data 2026 (Level-2A scene S2A_12SWB_20261126_0_L2A, via Earth Search, Element 84).
- RAP: Rangeland Analysis Platform v3 vegetation cover (rangelands.app). Citation and licence terms are not yet recorded in the registry.
- MTBS: Monitoring Trends in Burn Severity burned area boundaries (USGS and USDA Forest Service), via USDA Forest Service FSGeodata; use constraint: acknowledge the information source.
- RAVG: USDA Forest Service Rapid Assessment of Vegetation Condition after Wildfire (GTAC); perimeters via FSGeodata, CBI-4 national mosaic(s) 2017 via the FSGeodata Raster Gateway.
- BAER: USDA Forest Service Burned Area Emergency Response assessment boundaries and soil burn severity, via FSGeodata. Searched; no records in this AOI.
- USGS: 3D Elevation Program (3DEP) lidar tile listing, via The National Map (TNM Access API).
- USDA Forest Service (FSGeodata / EDW): administrative forest boundaries and National Forest System trails.
- USDA Forest Service: recreation sites (Rec_Infra_RecSite) defining the AOI.

