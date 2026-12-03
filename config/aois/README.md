# Areas of interest (AOIs)

AOI boundaries for focus sites live here as GeoJSON, one file per AOI, named
`<aoi_id>.geojson` (EPSG:4326), each with a `.meta.json`. They are built by
`scripts/04_define_aois.R` from the rules in `aoi_definitions.yaml`. To change
an AOI, edit that file, not the script, and re-run 04. Each GeoJSON carries
its provenance in its properties (source layer, feature IDs, method, review
note).

**Status 2026-12-03: PROVISIONAL, awaiting PI review.** Do not treat any
boundary as final. See `aoi_definitions.yaml` for each choice and its
alternatives.

| Planned site | aoi_id | GeoJSON | Method | Open question for the PI |
|---|---|---|---|---|
| Madera Creek | madera_creek | provisional | WBD HUC12 150503010601 | No "Madera Creek" in NHD; assumed Madera Canyon. 76% in forest. |
| Pinery Creek | pinery_creek | provisional | WBD HUC12 150502010402 + 150502010404 | Lower unit is mostly off-forest (31% in forest overall). Upper only? |
| Cave Creek | cave_creek | **not built** | none | 7 GNIS features named Cave Creek, 5 in the forests; choose one. |
| Cochise Stronghold, east | cochise_stronghold_east | provisional | rec sites 65000, 65059, 65042 + 1 km | |
| Cochise Stronghold, west | cochise_stronghold_west | provisional | rec site 65045 + 1 km | Add Council Rocks (65004) or Slavin TH (65055)? |
| Riggs Lake | riggs_lake | provisional | rec site 05169 + 1 km | |
| Pusch Ridge | pusch_ridge | provisional | Pusch Ridge Wilderness | FS boundary status is "Provisional, Subject to Change". |

`national` and `arizona_forests` are reserved aoi_ids for whole-extent fetches.
