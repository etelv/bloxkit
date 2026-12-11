# Retention, monetization and live ops: what F2P analysts measure (compiled 2026-12-11)

From GameAnalytics' benchmark reports (the only large-sample Roblox retention numbers found), Naavik, Deconstructor of
Fun, GDC (Voldex's slides), Game Developer, plus Roblox's Creator Hub and newsroom for fees and policy, PocketGamer.biz
and GamesBeat for dated facts, and University of Sydney research on manipulative design. Labels: **[DATA]** a sourced
number; **[OPINION]** an analyst's view; **[MOBILE]** may not transfer to Roblox. Unreachable at the time:
gamesindustry.biz, GDC 2026 schedule pages, mobilefreetoplay.com articles.

## 1. Retention

**Roblox benchmarks sit far below mobile: never use mobile targets** [DATA]

| Roblox, games with 1M+ MAU (Aug 2025–Jul 2026) | D1 | D7 | D30 |
| --- | --- | --- | --- |
| Median | 10.3% | 1.6% | 0.5% |
| 75th percentile | 12.9% | | |
| 90th percentile | 15.9% | | |
| Top 1% | 22.2% | 9.1% | 4.7% |

Median session 9.8 min per game (top 1%: 21.1); median daily playtime 22.4 min. GameAnalytics 2026 Roblox report,
https://www.gameanalytics.com/reports/2026-roblox-report (upd. 2026-09-01). Mobile for contrast [MOBILE]: median D1 ~22%,
D7 <4%, D30 ~0.7%; top quartile D1 >30%. https://www.gameanalytics.com/reports/2026-mobile-pc-gaming-benchmarks
(upd. 2026-08-24). Roblox retention has been falling (2023's D1 was 12–15%, on a broader sample): Dmitriy Byshonkov,
https://gamedevreports.substack.com/p/gameanalytics-key-roblox-and-roblox (2026-09-25).

- **Longer sessions go with higher retention and spend** [DATA]: median D1 4.31% for 0–3 min sessions vs 10–11.5% for
  19+ min; daily ARPPU $0.48 → $2.12. https://www.gameanalytics.com/reports/2025-roblox-report
- **The algorithm scores retention directly** [DATA/OPINION]: Roblox's Nick Tornow lists playthrough, D1, D7, playtime,
  payer conversion, ARPPU, co-play; extra playtime stops helping past a point ("the platform does not want creators to
  optimize for deeply time-consuming addiction loops"). WonderWorks' Zach Letter: "As long as we're in the 90th
  percentile across all those metrics, we know we're going to have a hit." Aylin Yazıcı, Deconstructor of Fun,
  https://www.deconstructoroffun.com/blog/how-to-build-a-real-business-on-roblox-in-2026 (2026-04-06). Window now 28
  days: Miikka Ahonen, Naavik, https://naavik.co/digest/robloxs-expensive-year-of-good-intentions/ (2026-08-16).
- **D1 / D7 / D30 drivers** (Roblox): D1 = clear loop, short first experience, fun "ideally in 5 minutes or less",
  "Avoid long tutorials", watch crashes and frame rate; D7 = progression with short and long goals ("If users progress
  too fast, they might run out of content"); D30 = end-game and social systems. https://create.roblox.com/docs/production/analytics/retention

**Onboarding: two studios, opposite results** [DATA, one studio each]
- Voldex (GDC 2024, Alex Singer & Andrew Rose, "Navigating the Differences Between Roblox and Mobile F2P"): arrow guides
  in Base Battles and Encounters: "+0% D1"; an on-rails tutorial plus a revamped first dungeon in Dungeon Quest: "+40% D1".
  https://media.gdcvault.com/gdc2024/Slides/GDC+slide+presentations/Rose_Andrew_Navigating_the_Difference.pdf ;
  https://gdcvault.com/play/1034775
- Century Games (CTO Xiang Shen, Naavik podcast, 2024-03-26): a forced mobile-style tutorial split friend groups
  (Roblox players "play in cohort"); LiveTopia launched with none; invited players were "three X or five X" more engaged;
  avatar customization raised session length ~30% in an A/B test.
  https://naavik.co/podcast/century-games-how-a-top-20-mobile-publisher-found-success-on-roblox/
- Reading [OPINION]: a tutorial works when it's fast, playable, and never separates friends.

**Social, reactivation, load time** [DATA, Voldex deck]
- 36%+ of weekly actives are reactivated players; a new icon on Encounters "doubled conversion and impressions".
- Mixing new with veteran players (Base Battles): ARPDAU +92% but D1 −15%.
- "33% of returning players don't engage with core loop but instead socialize"; a car-meet role-play feature in Driving
  Empire added 10% playtime.
- Load time [OPINION]: on low-end devices players "will wait three to five seconds and if it doesn't, then they leave."
  David Taylor, Naavik podcast, https://naavik.co/podcast/launching-a-roblox-game-studio-with-the-gang/ (2025-07-16)

**What hits do** [OPINION/DATA]
- Top games "take tried-and-true free-to-play game patterns and redesign them" for Roblox: menu and idle-timer mechanics
  become things players walk through; battle passes, limited events and collections are standard. Grow a Garden ≈
  FarmVille/Hay Day, Adopt Me ≈ Neopets, Dress to Impress ≈ Covet Fashion. Miikka Ahonen, Naavik,
  https://naavik.co/digest/predicting-the-next-big-hits-on-roblox/ (2025-07-06)
- Blox Fruits raises a level cap each update (one update doubled CCU overnight); Brookhaven's free customization brings
  players back; Adopt Me's neon pets (merge duplicates) drive trading, and updates are "just as much about building
  excitement"; "Every competitor is just a couple of clicks away on Roblox." Thomas Baker & David Taylor, Naavik,
  https://naavik.co/deep-dives/roblox-blox-fruits-brookhaven-adopt-me/ (2023-02-17)
- Viral peaks are short: Grow a Garden's 21.3M CCU (2025-06-21) was 7.6M an hour later, 14-day average 2.7M.
  https://www.pocketgamer.biz/robloxs-grow-a-garden-hits-industry-record-213m-concurrent-users-surpassing-pubg-fortnite-and-more/ ;
  Aaron Bush, Naavik, https://naavik.co/deep-dives/the-state-of-ugc-games-2026/ (2026-03-01)

## 2. Monetization and pricing

**Platform economics** [DATA]
- Creators keep 70% of Robux spent on their passes and products. https://create.roblox.com/docs/production/monetization
- DevEx $0.0038 per Robux since 2025-09-05 (was $0.0035); +42% for spend by age-checked US 18+ players in eligible games
  from 2026-06-08. https://www.sec.gov/Archives/edgar/data/1315098/000131509825000327/rblx-20250930.htm ;
  https://about.roblox.com/newsroom/2026/04/roblox-fuels-high-fidelity-games-over-18-players-increases-qualifying-devex-rate-42
- So 100 Robux of a player's spend ≈ 70 Robux to us ≈ $0.27 at DevEx. Developers' effective share of consumer spend is
  ~24–29% (Voldex deck citing Roblox Q4'23; GameRefinery, https://www.gamerefinery.com/roblox-deconstruction, 2020).

**Conversion and spend** [DATA]
- 3.80% of players paid anything in the year (4.2% in 2023). Per-game ARPPU for the year: median $0.70, top 10% $2.33,
  top 1% $55.31. (GameAnalytics 2026)
- ARPDAU examples: Brookhaven ~$0.02; Blade Ball ~10 Robux, called high. Naavik 2023 (above);
  https://naavik.co/digest/blade-ball-ugc-success/ (2023-10-24)
- "Adult users monetize 40% higher on average than younger players" (Naavik 2026). Bookings per DAU −2% and per payer
  −6% YoY in Q2 2026 (Naavik, 2026-08-16).
- Voldex: 50–81% of daily revenue from players older than 180 days; "96% of payers have spent less than $100 and
  represent 65% of total spend."

**Price ladders and entry prices**
- **Low entry prices work on Roblox** [DATA, Voldex]: moving from soft-currency offers (minimum 99 R$) to direct
  purchases from 5 R$: "+109% Daily Conversion, +30% D7 LTV". "Players are smart spenders": a pity system on Zo Samurai's
  gacha raised ARPDAU 7%.
- **But first purchases anchor** [OPINION; MOBILE survey, n=54]: "players' initial purchase might majorly (co-)determine
  their future monetization behavior"; "$2.99 offers get sent to players who would actually be more interested in a
  large pack at $19.99 or more." Julian Runge, Deconstructor of Fun,
  https://www.deconstructoroffun.com/blog/2024/4/8/free-to-play-starter-pack-pricing-when-conversion-is-king-we-may-price-too-low (2024-04-08).
  → Offer both a low entry item and a larger pack; test, don't assume.
- **Price testing** [DATA]: regional pricing, median +26% in the share of users spending (Philippines ~52%); Price
  Optimization median +4% earnings, Slap Battles 15%+ after *lowering* prices; needs 60,000+ transactions a month and
  prices read at runtime. Enrico D'Angelo, Roblox newsroom,
  https://about.roblox.com/newsroom/2025/04/roblox-launches-regional-pricing-for-in-experience-items (2025-04-22)
- **Segmenting** [DATA, case study]: retargeting returning users, ARPPU +150% (other tests ran at once); price points by
  deposit habit, ~+40% revenue. Elad Levy, Deconstructor of Fun,
  https://www.deconstructoroffun.com/blog/2025/8/18/5-real-cases-where-better-data-questions-drove-game-growth (2025-08-18)

**What players buy**
- Blox Fruits: soft currency, doublers, direct versions of random items, random power items, stat resets (Naavik 2023).
- Blade Ball: "90% of revenue comes from money purchases and premium case rolls"; players "spend some money or a lot of
  time to keep up" (Naavik 2023).
- Cosmetics alone rarely carry a game: Roblox runs its own avatar shop [OPINION]. David Taylor, Naavik,
  https://naavik.co/digest/roblox-developer-unit-economics/ (2022-07-24)
- Twin Atlas lets players earn small amounts of the paid currency through daily quests; role-play games monetize "a lot
  lower than something like an RPG". Naavik podcast, https://naavik.co/podcast/launching-original-ip-on-roblox/ (2025-05-07)

**Random items and dark patterns**
- Roblox's paid-random-items rules: see `roblox-official.md` §3.
- Classic F2P tricks to avoid [OPINION]: an intermediate currency that hides real cost, taking rewards away (loss
  aversion), pay-to-skip "fun pain" gates. Ramin Shokrizade, Game Developer,
  https://www.gamedeveloper.com/business/the-top-f2p-monetization-tricks (2013-06-26)
- 14 of 15 popular Roblox games used deceptive purchase design: fake "worth" or discount prices, near-miss visuals,
  prompts to spend after a loss, false countdowns. Marcus Carter et al., University of Sydney,
  https://www.sydney.edu.au/news-opinion/news/2026/05/17/inside-the-pay-to-play-world-of-roblox-targeting-children-.html (2026-05-17)
- Roblox's ranking now favours long-term retention, and 2025 hits that monetized hard per hour lost share (Naavik,
  2026-08-16). Avoiding these patterns is both right and rewarded.

## 3. Live ops

- Roblox: small updates every 2 weeks to a month, each under three weeks' work; content shouldn't be "immediately
  consumed by the majority of players"; events should take "weeks to exhaust"; "Without LiveOps updates, even dedicated
  players lose interest"; judge events by retention and sales during and after vs the weeks around them.
  https://create.roblox.com/docs/production/game-design/content-updates ; …/liveops-essentials ; …/liveops-planning
- Weekly is the norm for hits [DATA]: SpongeBob Tower Defense, built by 4 people in 6 weeks, then 52 weekly updates in a
  row; recommended launch timeline 5–8 weeks (Deconstructor of Fun, 2026-04-06). Blade Ball's weekly limited items
  "trains players to return weekly, especially on weekends" (Naavik 2023).
- "Admin Abuse" events (admins change settings live and hand out items): Grow a Garden won the August 2025 "Admin Abuse
  War" against Steal a Brainrot at 22M CCU (Naavik 2026); platform record 47.4M CCU that month.
  https://www.pocketgamer.biz/robloxs-peak-concurrent-user-count-hits-record-474m-as-steal-a-brainrot-and-grow-a-garden-compete/
- Monthly guild leaderboard seasons and battle passes (Twin Atlas, Naavik 2025-05-07); Adopt Me A/B-tested trading-hub
  designs for nearly a year with Roblox Experiments (GamesBeat, 2026-08-24,
  https://gamesbeat.com/roblox-announces-new-creator-tools-for-analytics-a-b-testing-and-live-ops-exclusive/).
