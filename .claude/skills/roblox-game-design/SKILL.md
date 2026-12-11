---
name: roblox-game-design
description: "Design Roblox games people enjoy, come back to and pay for: core loop, the first minutes, game feel, sessions and retention, progression pacing, store and Robux prices, live ops. Every rule cites a reputable source or this repo's live-chart benchmark."
when_to_use: "Pitching or designing a game, feature, level, obby stage or simulator economy; setting prices, passes, developer products, VIP, starter packs or a shop; onboarding, tutorials, daily rewards, notifications; 'players leave', low D1/D7 or playtime; 'is this fun?', 'what should this cost?'; reviewing a design or a pitch before it's built."
---

# Roblox game design: fun, coming back, fair prices

This skill turns design questions into decisions backed by evidence. It works in three layers:
- **What Roblox itself says** (`references/roblox-official.md`): how discovery ranks games, onboarding, monetization rules.
- **Designers' craft** (`references/craft.md`): loops, game feel, the first minutes, sessions, playtesting.
- **F2P analysts** (`references/f2p-analysts.md`): retention and pricing as the industry measures them.
- **What the top games do right now** (`research/benchmarks/<date>.md`, made by `npm run research -- benchmark`).

Each reference cites its sources and dates. The sections below already summarise them: open a reference when you quote one of its numbers or need more than the summary. Quote numbers from them, never from memory.

## How to use it (every step, in order)

1. **Name the decision.** Is it about the loop, the first session, game feel, coming back, progression, the store, or live ops? Read that section below.
2. **Check the data is fresh, and pick the right file.**
   - Open the newest `research/benchmarks/` file.
   - If it is more than 30 days old, or your genre has no file, run `npm run research -- benchmark [--genre <genre>]` first.
   - For one rival game, run `npm run research -- game "<name>"`.
   - **Which file wins:** use the genre's file when it covers 15 or more games, otherwise the all-genre file. When they disagree (VIP: R$249 for simulators, R$375 overall), quote both and say which you chose and why. A small genre file (the obby one has 7 games) still shows that genre's habits (obbies sell cheap skips), so lean on it for what to sell and on the larger file for price levels.
3. **Write the design.** Put it in the pitch, the game's `game.json` or the study. Every number in it needs a source:
   - a reference here;
   - a benchmark row;
   - or "a guess to test", with the test that would settle it.
4. **Run the checklists** at the bottom that apply. Answer each item "yes", or "n/a because …". An item left blank means the design isn't finished.
5. **Say what you used**: the skill, the references and the benchmark file, by date.

Bloxkit pieces that already implement these rules are named in each section. Use them rather than building new ones.

## What Roblox rewards (read this first)

- **Retention first, then money.** Roblox's recommendations ("Recommended For You") rank games on what players do after they find them:
  - Measured: play-through rate, first-play bounce (counts against you), play days, playtime (capped at 60 minutes a day), intentional co-play, spend days and Robux per user.
  - Measured over Day 1, Days 2–7 and Days 8–28 since June 2026.
  - Since August 2026, monetization also earns Home impressions. Roblox says outright that money can't rescue a game people don't return to.
  - Source: `roblox-official.md` §1.
- **More than 90% of traffic comes from Home.** A custom thumbnail is required to get Home impressions at all. A gameplay video lifted playtime by up to 39% in Roblox's tests. (§1)
- **Co-play is a ranking signal.** Co-play sessions run about 1.9 times longer than solo ones. (§1, §2)
- **AFK time doesn't pay.** Creator Rewards pay for being one of the first three games a spender plays each day, and for bringing in new players. (§2)
- **Most players are on phones, and many are young.** Kids and Select ratings decide who can even see the game. (§2, §3)
- **Realistic targets are Roblox's own, not mobile's.** Roblox games with 1M+ MAU (GameAnalytics, Aug 2025–Jul 2026):

  | | D1 | D7 | D30 |
  | --- | --- | --- | --- |
  | Median | 10.3% | 1.6% | 0.5% |
  | 90th percentile | 15.9% | | |
  | Top 1% | 22.2% | 9.1% | 4.7% |

  - Median session is 9.8 minutes. Mobile's median D1 of ~22% doesn't apply here.
  - A hit studio's rule of thumb is the 90th percentile on every metric.
  - Source: `f2p-analysts.md` §1.

## 1. Core loop

- **Build the loop before the content.** The core loop is the repeated act → see result → want more. Content made once is an "arc": new zones, events and stories. Arcs go on top of a loop that works. (craft §1: Cook, "Loops and Arcs")
- **Three nested loops, all visible:**
  - **Moment:** jump, mine, hit.
  - **Session:** clear a zone, fill a backpack and sell, win a round.
  - **Long term:** rebirth, collection, rank.

  Roblox's own definition requires the progression layer. Without it, a game is "repetitive, boring, and shallow". (craft §1)
- **Keep teaching.** Fun is learning patterns, and players get bored when the learning stops.
  - Add a new twist on an existing verb regularly. Our guess to test: every 2–5 minutes.
  - Teach each new obstacle or tool in four beats: introduce it safely, develop it, twist it, conclude. (craft §1: Koster; Mario's four beats)
- **Let players pick the difficulty inside the play, not in a menu.** Offer an easy and a hard route, optional hard stages, or a choice of zone to grind. (craft §1: Chen, "Flow in Games")
- **Make failure cheap, so players try again.** Difficulty is roughly the chance of dying times the cost of dying. Keep the cost near zero:
  - instant respawn;
  - respawn at the last checkpoint;
  - the next goal visible from where you respawn;
  - every hard part celebrated. (craft §1: McMillen)
- **In bloxkit:**
  - `KitServer.Obby` pieces are checked against the jump physics.
  - Gaps are at most 6.5 studs (AGENTS.md).
  - Upgrade curves come from `KitServer.Economy` (cost = base × rate^level). Pick the rates with the `roblox-simulator-economy` skill.

## 2. The first session

The first minutes decide D1. D1 feeds every later retention signal. (official §1–2)

- **Reward in the first 30 seconds; real fun within 5 minutes.** Roblox's docs say fun "ideally in 5 minutes or less". A top Roblox studio's rule is to hook players within 30 seconds and reward again every 5–15 minutes. (official §2; craft §3: Field-Draper, GDC 2024)
- **No text walls, no cinematic intro.**
  - Teach by doing: a beam or arrow to the first goal, the one button that matters highlighted, a hint only after a player has been stuck for a while.
  - Roblox's example shows the highlight at 11 seconds, because most players act within 10. (craft §3)
- **Follow the genre's conventions**, so players need no tutorial. Players learn from other players. (craft §3)
- **If there is a tutorial, make it fast and playable, and never separate friends.** The evidence splits:
  - Voldex's on-rails tutorial plus a better first dungeon raised D1 by 40%.
  - Its arrow guides elsewhere did nothing.
  - Century Games found a forced tutorial broke up friend groups, and launched its next game without one.
  - Source: `f2p-analysts.md` §1.
- **Load fast.** On low-end phones, players wait three to five seconds. Keep the first view light, and stream the rest (`roblox-performance`). (f2p §1)
- **Early wins:**
  - low first thresholds;
  - starter currency;
  - short, mid and long-term goals on screen;
  - end the first session on a designed high point;
  - make clear both *what* to do and *why*. (craft §3; official §2)
- **Mobile first.**
  - Design at 1100×620, scaled by `Ui.screen`.
  - Text 20 px or more.
  - Nothing in the thumbstick or jump corners.
  - Check with `npm run device`.
- **Measure it** with `AnalyticsService:LogOnboardingFunnelStepEvent`, one step per first-session beat. Onboarding is where most players are lost. (official §2; craft §5) Load `roblox-analytics` to add it.
- **In bloxkit:** `KitClient.Guide` (a line and marker to the next goal, hints only for stuck players) and `KitServer.Funnel` (the steps logged once each, in order, with `OnboardingStep` for the guide to follow). Blox Miner's `src/client/Onboarding.luau` puts them together.

## 3. Game feel

- **Every player action gets at least one visual and one sound.**
  - Pop and burst on collect.
  - A floating "+N".
  - A small camera nudge on a big landing.
  - A scale-punch on buttons.

  Add effects one at a time and keep the ones that say something about the world. (craft §2: Swink; Nijman; Jonasson & Purho)
- **Forgiving controls**, which matter most on touch:
  - **Coyote time:** a jump still works for 0.1 s after leaving a ledge. This is Celeste's shipped value.
  - **Jump buffer:** a press just before landing still jumps (about 0.1 s, a guess to test).
  - **Kill bricks** a little smaller than they look.
  - **Pickups and checkpoints** a little larger. (craft §2)
- **Hit-stop for combat:** a few frames, on the client only, shorter when many players are fighting. (craft §2: Sakurai)
- **In bloxkit:**
  - `KitClient.Fx` (burst, confetti, sound), `Ui.pop`, and `KitClient.Juice` (3D button edges, shines, attention wiggles on ready rewards, rainbow VIP edges, coins flying into their counter, reward popups with rays).
  - Glow and effects go through the `vfx-review` skill.
  - Effects are silent in test runs (`Fx.muted`).

## 4. Sessions and coming back

- **Social first.** A third of one top studio's returning players were "just socializing". (craft §4: Voldex)
  - Invited players were 3–5 times more engaged than organic ones. (f2p §1)
  - Lapsed players come back: 36% or more of one studio's weekly players were returning ones. A new icon doubled conversion. (f2p §1)
  - Make a plaza or lobby where players see each other's progress.
  - Let friends play together.
  - Add invite prompts and the referral system. (official §2)
- **Social proof:**
  - everyone's progress on screen (`KitClient.RaceMeter`);
  - an in-world leaderboard;
  - rare items visible on avatars;
  - podiums after rounds. (craft §4)
- **Rounds:** short rounds, an intermission in a social lobby, and spectating so eliminated players stay. (craft §4: Dress to Impress, Michael's Zombies)
- **Persistent progress:**
  - saved progress (`KitServer.Data`);
  - a goal one session away and a goal one week away, both always visible;
  - for simulators and tycoons, some offline growth shown as "while you were away".

  Don't design for AFK hours: Roblox stopped paying for them. (craft §4; official §2)
- **Reasons to return** (use as many as fit):
  - daily or streak rewards (Roblox's Engagement Rewards package; in bloxkit, `KitServer.Daily`);
  - timed growth;
  - limited events;
  - update days.

  Notifications: one a day at most, opt-in, never required, no fake urgency. (official §2) Roblox publishes no uplift figure for any of these, so test them.
- **Updates:**
  - Small ones every 1–4 weeks, each under three weeks of work. Bigger ones every 2–3 months.
  - Roblox calls weekly ideal and monthly the minimum.
  - Hits ship weekly. SpongeBob Tower Defense shipped 52 weekly updates in a row. Weekend events train players to return.
  - In our benchmark, 42 of 43 top-chart games were updated in the last 7 days, with a median of 1 day since the last update.
  - Events should take weeks to use up. Judge each one against the weeks around it.
  - Sources: official §2; f2p §3; benchmark 2026-12-11.

## 5. Progression and pacing

- **Number-go-up economies:**
  - costs grow geometrically (`base × rate^owned`, with rates near 1.07–1.15 in idle games) while income grows linearly, which makes natural walls;
  - milestone multipliers at round counts cause purchase spikes;
  - rebirth resets for a permanent boost;
  - put the walls just before a new zone or tier, with the next goal on screen. (craft §4: Pecorella)
- **Obbies:**
  - a checkpoint after every distinct challenge;
  - each section introduces, develops, twists and concludes one obstacle;
  - an easy beat or a view after each hard part. (craft §4)

  The no-checkpoint, round-timer obby (Tower of Hell) is a different design: see `research/tower-of-hell/study.md`.
- Run the numbers with the `roblox-simulator-economy` skill's calculator before writing them into Config.

## 6. The store and prices

Prices are in Robux. The creator receives the Robux after Roblox's share.

**What the top of the charts sells** (`research/benchmarks/2026-12-11.md`, 43 games from four charts; public data shows what games *offer*, not what sells):

| | Game passes | Developer products |
| --- | --- | --- |
| Games selling any | 39 of 43 | 42 of 43 |
| Items per game (median) | 7 | 120 (many catalogs pass 500) |
| Median price per game (p25–p75) | R$299 (149–450) | R$199 (99–399) |
| Cheapest item per game (median) | R$99 | R$19 |
| Dearest item per game (median) | R$749 | R$2,500 |
| Most-used price points | 99, 149, 299, 199, 399 | 99, 49, 149, 199, 100, 299 |

Passes by kind (games selling one, median price): VIP 21/43 (R$375), 2× / multiplier 19/43 (R$195), storage or slots 15/43 (R$149), cosmetic 14/43 (R$220), starter pack or bundle 14/43 (R$299), speed or movement 7/43 (R$199), luck 6/43 (R$299).

Obby leaders (`2026-12-11-obby.md`, only 7 games) price lower:
- passes median R$149;
- the cheapest product per game is about R$9;
- half of all products are under R$50 (skips and small boosts).

Simulators (`2026-12-11-simulation.md`, 43 games) look like the overall picture:
- 9 passes per game, with a median pass price of R$240 per game.
- The cheapest product per game is about R$10.
- Passes by kind (games selling one, median price): 2× 25/43 (R$199), VIP 16/43 (R$249), storage 13/43 (R$199), luck 12/43 (R$279), speed 11/43 (R$240), starter pack 11/43 (R$299).

**Rules:**
- **Know what a Robux is worth to us.**
  - We keep 70% of what players spend on our passes and products.
  - DevEx pays $0.0038 per Robux.
  - So R$100 spent is about R$70, or about $0.27.
  - Only ~3.8% of Roblox players pay anything in a year. Design the game for the 96% who don't. (f2p §2)
- **A ladder, not a single price.**
  - One impulse item under R$50, usually a developer product: a skip, a boost, a small currency pack.
  - The core passes around R$99–R$399: 2×, VIP, storage, a cosmetic.
  - One or two high items for the few who want them.

  The benchmark ladder runs from a cheapest item of about R$19 (products) or R$99 (passes) to a dearest of R$749 (passes) or R$2,500 (products). Roblox's docs ask for a range of price points and a welcome offer for first-time buyers. (official §3)
  - Voldex's evidence for a cheap first item: adding direct purchases from R$5 raised daily conversion by 109% and D7 LTV by 30%.
  - Against pricing everything low: first purchases anchor later spending, according to Runge's mobile survey.
  - So offer both a small entry item and a larger pack, and test them. (f2p §2)
- **Passes are permanent perks** (2×, VIP, a tool). **Products are repeatable:** currency, skips, boosts.
  - **A one-time starter pack** is a developer product, granted through `Receipts`, with a saved "bought" flag that hides the offer afterwards.
  - Make it a pass only if its contents are a permanent perk.
  - The benchmark sorts items by name, so its "starter / pack" row mixes passes and products.
  - Tourists buy immediate effects.
  - Regulars buy long-term value: passes, season passes. (official §3)
- **Sell what top games sell.** Speed (doublers, auto, skips), capacity (storage, slots), status (VIP, visible cosmetics), and direct versions of what players could otherwise grind for. Cosmetics alone rarely carry a game, because Roblox runs its own avatar shop. (f2p §2; benchmark pass kinds)
- **Never sell power that makes free play pointless.** Everything bought should also be earnable or optional, so retention isn't spent for money. Roblox ranks on retention first. (official §1)
- **Offer at the natural moment, not on join.** Examples:
  - a skip on a stage a player has failed several times;
  - more storage when the backpack fills;
  - a boost at the wall before a new zone. (official §1, August 2026)
- **Show live prices.** Read them with `MarketplaceService:GetProductInfoAsync`, not hard-coded, so regional pricing (passes, since March 2026), Roblox Plus discounts and price optimization apply. (official §3)
- **Paid random items** (eggs, crates bought with Robux, directly or through a currency):
  - odds shown as numbers summing to 100%, before purchase;
  - luck boosts show their effect as numbers;
  - honour `PolicyService`'s `ArePaidRandomItemsRestricted`.

  Breaking this can get the game removed. (official §3)
- **No dark patterns.** A 2026 University of Sydney study found deceptive purchase design in 14 of 15 popular Roblox games, and Roblox's ranking now favours games that keep players over games that squeeze them. (f2p §2)
  - no fake "worth" or discount prices;
  - no always-on "sales";
  - no fake scarcity;
  - no countdowns that reset;
  - no "ACT NOW" aimed at children;
  - no rewarded ads for under-13s;
  - no prompts to spend right after a loss;
  - no near-miss visuals.

  Prefer "View item" to "GET IT NOW". (official §3)
- **In bloxkit:**
  - Developer products only through `KitServer.Receipts` (each grant once, saved first). Coins through `KitServer.Economy`.
  - Game passes through `KitServer.Passes`: it checks ownership at join and after a purchase, applies perks from that live check (never saved data, since free trials make ownership temporary), and `Passes.owns` tells bought from trial before granting anything permanent. Its Studio hook `KitHooks.SetPass` fakes ownership for checks (Blox Miner's VIP in `tests/mine.server.luau`).
  - Product ids go in the game's `Config.products`. Michele creates the products in the Creator Dashboard; never create one yourself.
  - The technical side (prompts, receipts, subscriptions, free trials) is in the `roblox-monetization` skill.

## 7. Measure and playtest

- **Watch players without helping them.** Note what they *do*, not what they say. Players' problems are real; their fixes usually aren't. Test early with placeholder art, and test often. (craft §5: Valve)
- **Funnels:**
  - the first-session steps;
  - each obby stage;
  - each shop flow;
  - deaths per checkpoint and time per stage.

  The biggest drop is the thing to fix. (craft §5)
- **A/B tests** with Roblox Experiments, and live tuning with Configs. (official §2; craft §5)
- **Benchmarks** in Creator Analytics compare a published game with similar games. Read your D1, D7 and D30 against GameAnalytics' Roblox medians above, not mobile ones. (official §1; f2p §1)
- **Here:**
  - `npm run playtest` proves the rules;
  - driving a character proves the feel;
  - `npm run research -- track <game>` follows rivals over time.

## Checklists

**Pitch** (before anything is built):
- [ ] The core loop fits in one sentence, and the moment, session and long-term loops are named.
- [ ] The first 30 seconds give a reward, and the first 5 minutes reach the fun, with no text wall.
- [ ] There is a reason to play with friends, or to stay near other players.
- [ ] There is a goal one session away and a goal one week away, both shown on screen.
- [ ] There is a reason to come back tomorrow, and it isn't AFK time.
- [ ] The store ladder (impulse, core, high) is priced against the latest benchmark, with the file named.
- [ ] Nothing for sale makes free play pointless.
- [ ] It works on a phone: one thumb, text 20 px or more, controls clear.
- [ ] A study in `research/` or a benchmark row shows a game succeeding with something like it.

**First session:**
- [ ] A new player knows what to do and why within 10 seconds, without reading.
- [ ] A reward arrives within 30 seconds.
- [ ] Failing costs seconds, not minutes.
- [ ] Every action has a sound and a visual.
- [ ] Hints are timed for stuck players only.
- [ ] Funnel steps are logged.
- [ ] Driven like a new player on a phone (`npm run device`, and drive once).

**Store** (a new store; for a change to an existing one, report the items it fails as suggestions):
- [ ] Every price is worked out in what we keep (×0.7) and checked against the benchmark.
- [ ] Prices are read live (`GetProductInfoAsync`).
- [ ] There is an item under R$50.
- [ ] The core passes sit within the benchmark's middle half.
- [ ] The VIP, 2× and storage prices are checked against the benchmark's pass kinds.
- [ ] Offers appear at natural moments, not on join, and none are dark patterns.
- [ ] Random items show their odds, with the PolicyService fallback.
- [ ] Every grant goes through `Receipts`, and a test covers it.
- [ ] The product ids come from Michele.

**Retention review** (a live game losing players):
- [ ] Find where players drop: D1 (first session), D7 (progression) or D30 (updates and social).
- [ ] Fix the first session before anything later.
- [ ] Compare the update cadence and the badge funnel with the benchmark.
- [ ] Compare against similar games in Creator Analytics.
- [ ] Change one thing at a time, A/B tested where possible.

## Anti-patterns

- **A text tutorial on join.**
- **A shop popup before the first reward.**
- **Lives, or a respawn at the lobby,** in a skill game.
- **Paying, or designing, for AFK hours.**
- **Prices copied from one famous game.** Use the benchmark spread.
- **Hard-coded prices.**
- **Unclear odds.**
- **A big update every few months with silence in between.**
- **A solo game with no shared space.**
- **Numbers in a design with no source and no planned test.**

## Sources

All in `references/` with full citations, URLs and dates. In short:
- **Roblox's Creator Hub and staff DevForum announcements (2024–2026):** discovery, onboarding, retention, monetization, paid random items, Creator Rewards, pricing.
- **Designers:** Daniel Cook (Lostgarden), Raph Koster, Jenova Chen (CACM 2007), Edmund McMillen, Steve Swink, Jan Willem Nijman, Jonasson & Purho (GDC 2012), Masahiro Sakurai, Maddy Thorson (and Celeste's source), Mike Ambinder (Valve, GDC 2009), Mark Brown, Taylor Field-Draper (Gamefam, GDC 2024), Anthony Pecorella (Kongregate).
- **Analysts:** `references/f2p-analysts.md`.
- **Our own data:** `research/benchmarks/`.
