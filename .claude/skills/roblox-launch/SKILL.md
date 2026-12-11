---
name: roblox-launch
description: "Launch, measure and grow a Roblox game: readiness checks, soft launch, reading its analytics against benchmarks (retention, playtime, funnel, money, Home signals, stability), deciding what to fix first, thumbnails, ads, promotion and live ops. With bloxkit's launch, stats and thumbnails tools."
when_to_use: "Publishing a game or getting it ready to publish; 'how is my game doing', 'why aren't players coming back', 'what should I fix next', reading Creator Analytics or the Analytics API; thumbnails, icons, ads, YouTubers, events, notifications, update cadence; a weekly review of a live game."
---

# Launching and growing a Roblox game

On Roblox, launch is the start of a loop, not the end of a project: release small, measure, fix the biggest problem, update, and repeat. Most players arrive from Home recommendations, which rank games on how new players behave after they find them: return visits over 28 days, playtime, first-play bounce, co-play and spending. So the order matters:
1. Make sure it works.
2. Fix the first session.
3. Then promote.

Promotion poured into a game players leave fast is mostly wasted. (`roblox-game-design/references/roblox-official.md` §1; `f2p-analysts.md` §1)

## The tools

| Command | What it does |
| --- | --- |
| `npm run launch -- games/<game>` | Readiness: place set, name, description, genre, icon, thumbnails, copying off, every pass and product id in Config made and for sale, funnel and analytics key in place. Fails on anything that would hurt a launch, then lists what only the dashboard shows. |
| `npm run thumbnails -- games/<game>` | Candidate store images from the built map (no HUD): four views cropped to 1920×1080, and a 512 px icon crop. Starting points to touch up, not final art. |
| `npm run stats -- games/<game>` | The scorecard for the last 28 days. Each metric is compared against Roblox's benchmark of similar games (p50 and p90) or, without one, GameAnalytics' Roblox medians, then marked top, ok or LOW, with "fix first" advice. Saved to `research/stats/<game>/<date>.md` and `.json`, with the change since the last one. |
| `npm run stats -- games/<game> --funnel` | The onboarding funnel step by step (`KitServer.Funnel`), and the step that loses the most players. |
| `npm run stats -- games/<game> --platforms` / `--economy` | D1, playtime and FPS by platform; coins earned and spent by type. |
| `npm run stats -- games/<game> --metric <Name> [--breakdown <Dim>]` | Any metric (`references/analytics-api.md` lists them). |
| `npm run research -- track <game>` | Public numbers over time (players, visits, favourites, likes), no key needed: for rivals too. |

`npm run stats` needs an Open Cloud API key with the game's `universe.analytics:read` permission, kept in `.env` as `ROBLOX_API_KEY` (git-ignored). Making it is Michele's job:

1. Creator Dashboard → Credentials → API Keys, create a key.
2. Under Access Permissions, add the game.
3. Choose the universe-analytics system, and the read operation.

Never print the key, put it in a commit, or write it into a report.

## 1. Before launch

- [ ] `npm run verify -- games/<game>` is green on the build you'll publish (all four devices).
- [ ] `npm run launch -- games/<game>` passes, and its by-hand list is done:
  - API access on;
  - the Experience Questionnaire (it sets the content rating and who can see the game);
  - a custom thumbnail (without one there are no Home impressions);
  - server fill that lets friends join.
- [ ] The first session follows `roblox-game-design` §2: a reward in 30 seconds, fun in 5 minutes, and funnel steps logged.
- [ ] A first update is planned for week one.

## 2. Soft launch

Publish without fanfare, bring the first players yourself, and read the numbers before spending on growth.

- **The first players:**
  - friends and a few playtesters on phones, watched without helping (`craft.md` §5);
  - a small ad budget is fine. Ad-sourced players don't count toward Home ranking either way: they're a sample to measure, not a ranking boost (`roblox-growth`).
- **Enough data:** about a week, and around 100 daily players before Roblox shows benchmarks of similar games. Below that, compare against your own earlier builds.
- **Don't promote yet** if day-1 retention sits under Roblox's median, about 10% (GameAnalytics, games with 1M+ MAU). The top 10% reach 16% or more.

## 3. Measure and decide what to fix

Run `npm run stats` once a week, plus a day or two after each update. Fix the first problem you find, in this order:

1. **Crashes and frame rate** (`ClientCrashRate15m`, `ClientFpsP10`): nothing else matters if the game breaks on phones. → `roblox-performance`, and `--platforms`.
2. **Leaving in the first minute** (`RFYDuration0To60`): load time and what's on screen at spawn.
3. **Day 1** (`ForwardD1Retention`): the first session. Run `--funnel`, find the step that loses the most players, and fix that step. → `roblox-game-design` §2.
4. **Playtime per player and session length:** the core loop and its goals. → `roblox-game-design` §1 and §4.
5. **Day 7:** progression, meaning a goal a session away and one a week away. → §4 and §5.
6. **Money** (`PayingUsersCVR`, `AverageRevenuePerUser`): only once retention holds. An impulse item under R$50, and offers at natural moments. → §6.
7. **Day 30:** updates, events, social systems. → live ops below.
8. **Home play-through rate** (`RFYPlayThroughRate`, `ImpressionCVR`): thumbnails and icon. → promotion below.

**Rules for changes:**
- Change one thing at a time, and say which number it should move.
- A/B test with Roblox Experiments. They run 14–60 days; read the whole window, not day 2.
- Compare across Roblox's measurement change of 2026-10-12 with care.

## 4. Promote

- **Thumbnails and icon.**
  - Show the best moment, readable on a phone-sized tile, with a character doing the thing.
  - Make candidates with `npm run thumbnails`.
  - Keep 2–5 in the Home thumbnail pool and let personalization pick winners. Judge them by qualified play-through rate (`ThumbnailQualifiedPTR`, `--metric`).
  - Only change the icon through an experiment. In one studio's data, a new icon doubled conversion and impressions (`f2p-analysts.md` §1).
- **A gameplay video on the place.** In Roblox's tests, games with one got up to +39% playtime from Home and +47% quality plays (`roblox-official.md` §1).
- **Sponsored ads.**
  - 16:9 images, up to 10 per campaign.
  - Judge cost per play and earnings in Ads Manager after 48 hours and after the learning phase.
  - Spend, impressions and clicks are also in `--metric SponsoredAdsSpendUsd` and the neighbouring ad metrics.
- **Creators and short video.** YouTube and TikTok drove 2025's breakout hits (`f2p-analysts.md` §1). A moment worth clipping (a big reward, a fail, a rare find) is a design feature.
- **Events and notifications.**
  - Experience Events: players RSVP with "Notify Me"; the Trending Events sort needs 1,000+ RSVPs.
  - Experience notifications: opt-in only, at most one a day, never with fake urgency (`roblox-official.md` §2).
- **Friends.** The referral system (`ReferredByPlayerId`) rewards both the inviter and the new player. In one studio, invited players were 3–5 times more engaged than organic ones.

## 5. Live ops

- **Cadence:**
  - Small updates every 1–4 weeks, each under three weeks' work. Weekly is the norm for hits: SpongeBob Tower Defense shipped 52 weekly updates in a row.
  - Bigger features every 2–3 months.
  - Put the update log in the description.
- **Events** should take weeks to use up. Judge each one by retention and sales during and after it, against the weeks around it. Don't let event rewards break the economy (`f2p-analysts.md` §3).
- **After every update:** run `npm run stats` a day or two later, and write what moved, and why you think it did, in `research/stats/<game>/`.

## Weekly review (checklist)

- [ ] `npm run stats -- games/<game>`: what's LOW, and what changed since last week.
- [ ] `--funnel`: is the worst step the same as last week?
- [ ] `--platforms`: is any device far below the others?
- [ ] One fix chosen from the order in §3, with the number it should move, and the experiment if there is one.
- [ ] Next week's update planned. Is any event or season due?
- [ ] Rivals: `npm run research -- track <them>`.

## Sources

- `references/analytics-api.md`: the Analytics Query and Benchmarks APIs, read 2026-12-11.
- `roblox-game-design/references/roblox-official.md`: discovery, onboarding, notifications, events, Creator Rewards.
- `roblox-game-design/references/f2p-analysts.md`: retention benchmarks, viral hits, live ops cadence, ads.
- `roblox-growth`: ads, thumbnails, experiments and the Kids & Select gate, in depth.
