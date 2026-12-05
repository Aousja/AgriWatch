# Current integration boundary - 2026-12-04

Physical-device corrections do not depend on AI. Existing EnvironmentalRepository and 126 boundaries remain unchanged. The V2 exports, reviewed crosswalk, per-indicator coverage and actual response fixtures are still required. ERA5-Land, CHIRPS, MODIS, SMAP and Sentinel-2 are pipeline context; NASA IMERG and NOAA forecast sources were additionally reported by the owner, not verified deployed APIs. No production model/schema is assumed. No observations, recommendations, warnings or forecasts were fabricated. General authenticated advisory remains separate from future environmental/model integration.

---

# AgriWatch provisional AI and observation integration plan

## Authoritative geographic handoff — 2026-12-04

The user confirmed the V2 source is the Colab-mounted Google Drive directory `/content/drive/MyDrive/AgriWatch_V2/`. It is not a path available to this Windows workspace. Final matching is explicitly deferred until the user exports the authoritative files. Preserve the existing 126 district boundaries; no unmatched district names or replacement boundaries can be inferred from counts.

V2 counts supplied by the user: 160 districts + 577 tehsils + 603 directly modeled settlements = 1,340 directly modeled locations; 145,506 settlement registry entries are mapped locations, not 145,506 direct model outputs. Coverage still needs to be supplied per indicator, date and model version.

Requested export package (filenames below are proposed handoff names, not claims that files already exist):

| File | Required contents |
|---|---|
| `manifest.json` | Catalog/version, generation date, source pipeline revision, licensing, CRS, counts and file checksums |
| `districts.json` | All 160 canonical string IDs, province IDs, official English/Urdu names, aliases, effective dates, split/merge/rename links |
| `tehsils.json` | All 577 canonical IDs with district parent IDs and effective dates |
| `settlements.json` | All 145,506 registry IDs, parent tehsil/district IDs and coordinates with CRS |
| `modeled_locations.json` | Explicit 1,340 modeled IDs and levels, including the 603 settlement subset; no inference from registry membership |
| `coverage.json` | Location ID + catalog + indicator + model/dataset version + covered time range; direct/parent estimate/mapped-only/unavailable status |
| `boundaries.geojson` or GeoPackage | Authoritative geometry keyed by canonical IDs, boundary dates, CRS and source/license |
| `mobile_v1_crosswalk.json` | Reviewed source catalog + source boundary ID to target catalog + target ID/level; exact/split/merge/unmatched relation, reviewer/evidence; aggregation rules for parent estimates |
| `identifier_schema.json` | Exact ID field names, types, uniqueness scope and null semantics; retain leading zeros; never reuse display names as IDs |
| `response_fixtures.json` | Actual observation/history/prediction/forecast examples and unavailable/error cases, units, timestamps, sources, horizons and model versions |

Existing mobile IDs are exported in `docs/geography/mobile_boundary_inventory.json` from dataset format version 1, boundary year 2019, geoBoundaries gbOpen PAK ADM1/ADM2. All 126 rows remain unreviewed; pipeline IDs remain null. Display-name spelling differences, abbreviations and Urdu labels are search concerns only. The exact missing/unmatched administrative areas and future identifier syntax remain unknown until export. A numerical difference of 34 does not identify 34 missing districts.

An observed local naming divergence is `Nawabshah` in the mobile/reference display labels versus `Shaheed Benazirabad` in the institutional access-request district list. Treat this as a review candidate, not an asserted ID equivalence. `Matiari` and `Dera Ghazi Khan` appear consistently in the inspected mobile/reference label sources. The exported inventory retains exact names; no normalization or translation changes the underlying boundary IDs. Future exports must carry aliases explicitly and identify administrative validity dates.

Reuse `GeographicCrosswalk` and `EnvironmentalRepository`, not a second interface. The transport adapter must resolve a reviewed unique mapping, validate response geography and coverage, and retain parent-area provenance. Split/merge mappings require an explicit reviewed aggregation strategy; current resolver intentionally refuses ambiguity. Existing panels support all six indicators, history and forecasts; they now show dataset versions and forecast horizons as well as issue/observation dates. No URL or server JSON schema is fixed by this client vocabulary.

Status: proposal, not an implemented server API. No endpoint, schema or model deployment is authorized by this document.

## Boundary

Keep UI dependent on a monitoring repository, with an HTTP adapter behind it once the backend contract is agreed. Keep Firebase token acquisition and existing ChatApi separate. Do not route monitoring requests through advisory chat or derive scientific readings from generated prose. UI state should represent loading, available, stale, unavailable and failed independently of a numeric value. Null is not zero; unavailable is not low risk.

Proposed repository operations: resolveLocation(catalogVersion, id), latest(location, indicators), history(location, indicators, start, end), forecasts(location, indicator, issuedAfter), alerts(location). Cancellation/request generation guards must prevent old district responses replacing the new selection. Cache successful observations by geographic ID, dataset/model version, indicator and time range; show observation time and cached/stale status. Never cache authenticated farm records globally or reuse them after account changes.

## Proposed endpoints

| Endpoint | Purpose |
|---|---|
| GET /v1/geography?level=&parent_id=&cursor= | Versioned paginated province/district/tehsil/settlement catalog |
| GET /v1/monitoring/observations?location_id=&indicator=&start=&end= | Latest or historical observations and statistical indices |
| GET /v1/monitoring/forecasts?location_id=&indicator= | Forecast issue time, valid interval and horizon |
| GET /v1/monitoring/coverage?location_id= | Per-indicator spatial and temporal coverage |
| GET /v1/alerts?location_id=&cursor= | Authoritative alerts, source, issue/expiry times |

All names remain provisional. Existing authorization and server ownership checks apply. No credentials embedded in UI. Timeouts, bounded retries for idempotent reads, 401 refresh through existing auth, and explicit 403/404/429/5xx handling are required.

## Response envelope

```json
{
  "contract_version": "provisional-1",
  "location": {"id": "<canonical-id>", "level": "district", "catalog_version": "<version>"},
  "indicator": "soil_moisture",
  "availability": "unavailable",
  "reason": "not_integrated",
  "kind": "observation",
  "value": null,
  "unit": "m3/m3",
  "observed_at": null,
  "period_start": null,
  "period_end": null,
  "issued_at": null,
  "valid_from": null,
  "valid_to": null,
  "source": null,
  "dataset_version": null,
  "model_version": null,
  "confidence": null
}
```

This is an unavailable schema example, not an agricultural record. Confidence must identify its meaning/calibration and be omitted unless actually supplied. Model scores are not automatically probabilities. Forecast issue time differs from observation and target time. Return UTC ISO-8601 timestamps; define aggregation windows and timezone explicitly.

## Indicators and provenance

Rainfall: mm with accumulation period (CHIRPS or agreed source). Temperature: degrees Celsius with statistic/time window (ERA5-Land or weather service). Soil moisture: specify volumetric m3/m3 versus relative percent, depth, and sensor/product (SMAP or agreed source). NDVI: dimensionless, product-specific scale and quality mask (MODIS/Sentinel-2). SPI: dimensionless statistical index with accumulation window and baseline period. Drought risk: validated classification/probability with documented thresholds and model version. Irrigation recommendations require a validated separate decision service, field inputs and limitations; manual recurring schedules remain user-entered records.

## Geography

Verified mobile asset: version 1, boundaryYear 2019, geoBoundaries gbOpen PAK ADM1/ADM2, 7 province/territory boundaries and 126 district boundaries. The 160-district pipeline cannot be treated as the same catalog. A reviewed crosswalk and coverage reconciliation are required before serving model outputs through this map.

The supplied mobile asset contains display boundary IDs and names; these must not be assumed to match model IDs. Create a reviewed crosswalk between boundary ID + boundary year and canonical pipeline ID + catalog version. Handle renamed/split districts and ambiguous names explicitly. No name-only joins for scientific data. The reported pipeline counts (160 districts, 577 tehsils, 145506 settlements) are project context, not a verified mobile catalog. Require coverage per location/indicator; settlement coverage does not imply direct modeling. Label parent-area estimates with source spatial resolution and aggregation method. Do not manufacture tehsils or settlements to fill the UI.

## Backend work requiring approval

Owner-scoped field, routine and event persistence: proposed IDs, owner identity, name, crop, acres, canonical location, created/updated/version; events reference an owned field. Enforce farmer permission and ownership server-side; cascade/archive policy needs agreement. Add optimistic concurrency, delete confirmation, retry/idempotency and migration strategy. Do not store these as global settings. Photos require approved storage/upload rules. Push alerts require provider, permission, subscription ownership and delivery preferences.

## Connecting real outputs

1. Confirm catalog crosswalk, units, provenance, quality masks and coverage with pipeline team.
2. Approve server endpoints/security and validate real response fixtures, missing data and timestamps.
3. Implement adapter and typed parsing, including unknown statuses and malformed responses.
4. Connect repository state to existing district panels; preserve unavailable states.
5. Test district-switch races, offline cache, expiry, authorization, source labeling and forecast horizons.
6. Validate outputs against pipeline records; obtain model-team acceptance before enabling production predictions.

## Implemented client boundary — 2026-12-03

Added lib/features/explore/models/environmental_record.dart and services/environmental_repository.dart. These are provisional Dart interfaces, not an agreed server JSON contract. GeographicIdentity carries ID, level and catalog version. EnvironmentalRecord separates observation/history/forecast/prediction, availability, finite value/unit/source, observation period, issue/valid dates, model/dataset version, cache timestamp, spatial resolution and optional uncertainty description. Available readings require provenance and observation timing; unavailable records reject numeric values; forecasts require issue and validity dates. An unconnected repository throws an explicit unavailable exception rather than returning an empty history.

The existing district UI continues to show unavailable data. It is NOT yet connected to this interface through a real adapter; that wiring requires agreed units, canonical IDs, coverage and real response fixtures. Do not treat these files as model deployment or a finished state-management migration. Risk alerts and recommendations still need separately validated domain contracts. The existing ChatApi remains separate and continues to use its established authenticated endpoint.

Urdu district labels were added for search/display only. They do not establish a model crosswalk or extend the 126-boundary geography. Pipeline counts supplied by the user remain unverified in the mobile asset. Parent-area estimates must retain their actual spatial scope; a district soil-moisture estimate must never be relabelled as a farm sensor reading.

## Geographic handoff and UI wiring continuation

Correct pipeline distinction supplied by the team: **160 districts, 577 tehsils, 603 directly modeled settlements, 145,506 mapped settlement registry entries**. These counts are not a guarantee of coverage for each indicator/date. The mobile asset remains version 1 / 2019 geoBoundaries gbOpen PAK ADM1/ADM2 with 126 district boundaries. No pipeline catalog was found in the supplied mobile/reference workspace, so the exact missing 34-or-more split/renamed areas cannot be inferred by count subtraction.

`docs/geography/mobile_boundary_inventory.json` exports all 126 current IDs, English names and province labels, with every pipeline mapping explicitly unreviewed. Regenerate with `node scripts/geography_inventory.cjs`. Example current boundary ID: 60131773B93066332735048 (Khuzdar). IDs are strings, not integers or presumed pipeline codes. Urdu labels and spelling normalization remain search aids only.

Required files from the AI team:
- Versioned district catalog (160 rows) with canonical string IDs, province IDs, names/aliases, administrative validity dates and rename/split/merge relationships.
- Versioned tehsil catalog (577 rows) with parent district IDs; settlement registry (145,506 rows) with parent tehsil/district IDs.
- Explicit modeled settlement subset (603 IDs) and per-indicator coverage/aggregation metadata; distinguish direct models, parent-area estimates, mapped-only and unavailable locations.
- Licensed GeoJSON/GeoPackage boundaries with stable IDs and CRS (plus source/date/version) if the map should cover the newer catalog.
- Reviewed crosswalk from the exported mobile IDs/catalog to model catalog IDs, including ambiguous and unmatched areas. Names alone cannot establish compatibility.
- Actual observation/forecast response fixtures with units, source, timestamps, forecast issue/target period, model/dataset versions and uncertainty only where validated.

`GeographicCrosswalk` now resolves only reviewed unique mappings and refuses ambiguous split/merge mappings. It contains no invented entries. The future adapter must resolve the mobile catalog before requesting model IDs; parent estimates must retain their actual spatial scope.

`EnvironmentalPanel` now connects Explore overview/history/outlook/weather UI state to the existing EnvironmentalRepository. Default requests explicitly fail unavailable, with loading/retry states. Injecting a validated adapter will render values/units, source, geographic scope, observation/issue/valid dates, kind and cached/stale labels. District changes replace requests; old responses and foreign-catalog records cannot populate the new district. Alerts remain separate and unavailable rather than treating measurements as warnings. No endpoint or fake data was added. Map classification coloring, dashboard observations and validated recommendations still require adapters/coverage/threshold contracts.
