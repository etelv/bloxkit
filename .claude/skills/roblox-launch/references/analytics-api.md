# Roblox Open Cloud Analytics: the API `npm run stats` uses (read 2026-12-11)

Read from Roblox's Creator Hub (https://create.roblox.com/docs/cloud/guides/analytics, …/analytics/metrics,
…/analytics/benchmarks, https://create.roblox.com/docs/cloud/reference/features/analytics) and two DevForum threads
(https://devforum.roblox.com/t/open-cloud-analytics-query-api-is-live-beta-%E2%80%94-tested-documented-with-a-client/4753664,
https://devforum.roblox.com/t/new-opencloud-apis-for-analytics-events-experiments-and-thumbnail-personalization/4828676,
2026-08-24). The Query API is **Beta** and Benchmarks **Experimental**: names and shapes can change, so re-read the
metrics page before relying on a metric that isn't in `tools/analytics.mjs`.

## Access

- An Open Cloud **API key** (Creator Dashboard → Credentials → API Keys) with the game added under Access
  Permissions and the **`universe.analytics:read`** operation of the **`universe-analytics`** system. Sent as the
  `x-api-key` header. OAuth 2.0 is listed as accepted, but no OAuth scope is named; Studio's own token isn't mentioned.
- In bloxkit the key goes in `.env` at the repo root (`ROBLOX_API_KEY=…`; git-ignored) or the environment. Never in a
  file that's committed, a log or a report.
- The game's **universe id** is `game.json` `place.universeId`.

## Endpoints (base https://apis.roblox.com)

| | |
| --- | --- |
| `POST /analytics-query-api/v1/universes/{universeId}/metrics` | a metric's time series |
| `POST /analytics-query-api/v1/universes/{universeId}/dimension-values` | the values a dimension takes (e.g. funnel names) |
| `GET /analytics-query-api/{path}` | poll a long query: `path` from the first response |
| `POST /analytics-benchmark/v1/universes/{universeId}/benchmarks` | percentiles of similar games |

Query body: `metric`, `granularity` (`OneDay`, `OneWeek`, `OneMonth`, `None`; `OneMinute`/`HalfHour`/`OneHour` for
performance), `startTime` (RFC 3339, inclusive), `endTime` (**exclusive**), optional `breakdown` (dimension names),
`filter` (`[{ dimension, values: [...], operation: "In" | "NotIn" | "GreaterThan" | … }]`), `limit` (top-N, only with
`granularity: "None"` and a breakdown). Results are bucketed in UTC.

Response: `{ path, done, metadata, response: { values: [ { breakdowns: [{ dimension, value, displayValue? }],
dataPoints: [{ time, value, status? }] } ] } }`. Most come back `200` with `done: true`; big ones `202` with
`done: false`, then poll `GET …/{path}` until `done`. A failure is `done: true` with `error: { code, message }`.
`status` per point: `Valid`, `Projected` (an estimate), `NotStatisticallySignificant` (too few players). Days with no
activity may be missing rather than zero (community observation).

Benchmarks body: `metric`, `startTime`, `endTime` (**inclusive** here; at most 400 days), optional `benchmarkType`
(`BENCHMARK_TYPE_GENRE`, `BENCHMARK_TYPE_SIMILARITY`, `BENCHMARK_TYPE_TOP_EXPERIENCES`), `percentiles` (10, 50, 90
only; default 50 and 90, or 10 and 50 where lower is better). Response: `{ result: { values: [ { breakdownValue:
[{ dimension: "Percentile", value: "50" }], dataPoints: [...] } ] }, availableTypes, objective }`; `result: {}` when
there's no data (Creator Analytics needs 100+ DAU for similar-game benchmarks).

## The metrics that matter most (full catalogue: the metrics page)

| Area | Metrics |
| --- | --- |
| Retention (OneDay) | `ForwardD1Retention`, `ForwardD7Retention`, `ForwardD30Retention`, `DailyCohortRetention`, `DauMauStickiness` |
| Engagement | `DailyActiveUsers`, `MonthlyActiveUsers`, `AveragePlayTimeMinutesPerDAU`, `AverageSessionLengthMinutes`, `TotalPlayTimeHours`, `Visits`, `TotalSessionsEndedInBucket` (new users' first-session length, by `SessionTimeBucket`) |
| Money | `DailyRevenue`, `PayingUsers`, `PayingUsersCVR`, `AverageRevenuePerUser` (ARPDAU), `AverageRevenuePerPayingUser`, `ItemMonetizationRevenue` (by `ProductKey`, hourly) |
| Acquisition | `UniqueUsersWithImpressions`, `ImpressionCVR`, `ClickCVR`, `EndToEndCVR`, `QualifiedEndToEndCVR`, `UniqueUsersWithPlaySessions` |
| Home recommendations (OneDay) | `RFYPlayThroughRate`, `RFYDuration0To60` and `RFYDuration61To180` (first-play bounce), `RFYD1Playtime`, `RFYD2To7PlayDays`, `RFYD8To28PlayDays`, `RFYD1CoplayDays`…, `RFYD1SpendDay`… |
| Funnels (`None`, by `FunnelStep`; filter `FunnelName`) | `FunnelUserStepCompletionRate`, `FunnelUserChurnRate`, `FunnelUserOverallCompletionRate`, `FunnelUserTotalCount`; `FunnelCohortCompletionRate` (OneDay) |
| Economy | `EconomyTransactionAmount`, `EconomyTransactionCount` (by `FlowType`, `TransactionType`, `ItemSku`), `EconomyAverageWalletBalance` |
| Custom events | `CustomEventCount`, `CustomEventCountUser`, `CustomEventSumValue`… (filter `CustomEventName`) |
| Performance (28 days kept) | `ClientFpsP10`/`P50`, `ClientCrashRate15m`, `ClientMemoryUsageP90`, `OomUnexpectedExits`, `PeakConcurrentPlayers`, `ServerFrameRateP10`, `ServerCrashCount` |
| Thumbnails (30 days) | `ThumbnailImpressions`, `ThumbnailQualifiedPTR`, `ThumbnailL7QualifiedPTR`, `ThumbnailWinningSegments` (by `ThumbnailAsset`) |
| Ads | `SponsoredAdsImpressions`, `SponsoredAdsClicks`, `SponsoredAdsSpendUsd` (by `AdId`, `CampaignId`) |

Common breakdowns: `Platform`, `Country`, `AgeGroupV2`, `IsNewUser`, `AcquisitionSource`, `OperatingSystem`.
Standard metrics are kept 1,468 days; performance and data-store metrics 28.
