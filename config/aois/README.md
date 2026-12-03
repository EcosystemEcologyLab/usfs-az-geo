# Areas of interest (AOIs)

AOI boundaries for focus sites live here as GeoJSON, one file per AOI, named
`<aoi_id>.geojson` (EPSG:4326). Fetch functions cache by source and AOI under
`data/raw/<source>/<aoi_id>/`.

None of these AOIs has been drawn yet. Each will be added when its boundary
has been decided. Do not create a boundary by guessing.

| Planned site | aoi_id (proposed) | GeoJSON | Notes |
|---|---|---|---|
| Madera Creek | madera_creek | pending | |
| Pinery Creek | pinery_creek | pending | |
| Cave Creek | cave_creek | pending | |
| Cochise Stronghold, east | cochise_stronghold_east | pending | |
| Cochise Stronghold, west | cochise_stronghold_west | pending | |
| Riggs Lake | riggs_lake | pending | |
| Pusch Ridge | pusch_ridge | pending | |

`national` and `arizona_forests` are reserved aoi_ids for whole-extent fetches.
