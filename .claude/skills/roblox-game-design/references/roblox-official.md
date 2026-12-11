# What Roblox itself says: discovery, retention, monetization (compiled 2026-12-11)

Read from Roblox's Creator Hub docs (create.roblox.com, which carry no dates: "undated" below, read 2026-12-11),
Roblox-staff DevForum announcements and the Roblox newsroom. Roblox changes these often: open the link before
relying on a number, and note the date you read it. Roblox does **not** publish D1/D7 benchmarks per genre, median
prices, conversion or payer rates, or any uplift figure for daily rewards or notifications; anything claiming those
as "official" is wrong.

## 1. Discovery: what gets a game shown

- **Recommended For You ranks on what players do after they find a game, weighted to long-term retention.** Key
  signals: play-through rate from RFY, first-play bounce rate (negative), play days per user, playtime per user (capped
  at 60 min per user per game per day); important: intentional co-play days, qualified play sessions, spend days, Robux
  spent per user. Per-user averages, so small games aren't penalised.
  https://create.roblox.com/docs/discovery (undated)
- **June 2026: the window went from 7 to 28 days** (Day 1, Days 2–7, Days 8–28). qPTR was dropped; PTR and first-play
  bounce rate added. Only players who came organically from RFY count.
  https://devforum.roblox.com/t/recommended-for-you-algorithm-improvements-that-better-value-long-term-retention/4684575 (2026-06-15);
  https://about.roblox.com/newsroom/2026/06/optimizing-discovery-great-games-reach-millions-players-roblox (2026-06-15)
- **August 2026: monetization also drives Home impressions**, live for everyone from 2026-08-20: "Both long term
  retention and monetization drive impressions on Roblox", but "Monetization alone can't create a sustainable game if
  players aren't enjoying the experience enough to stay and return." Low retention → fix the first session, core loop
  and reasons to return first; high retention → add optional, fairly priced offers at natural progression moments.
  https://devforum.roblox.com/t/boost-your-discovery-by-building-games-people-want-to-play/4779042 (2026-08-06, upd. 2026-08-20)
- **Discovery FAQ:** no single signal decides; a strong Day 8–28 signal is "very unlikely" if Day 1 and Days 2–7 are poor;
  retention first, then monetization; ads don't downrank (ad-sourced players are excluded); new games get PTR and bounce
  signals immediately; finite/story games aren't penalised for lower long-term retention; giveaway-led promotion,
  mismatched metadata and near-duplicates reduce exposure. https://create.roblox.com/docs/discovery-faq (undated)
- **A custom thumbnail is required** to get any homepage-recommendation impressions. https://create.roblox.com/docs/discovery
- **Ranking is age-aware**: younger players favour shorter games, older ones deeper games they return to; Roblox is
  testing rewarding games that bring new players to the platform.
  https://about.roblox.com/newsroom/2026/09/rdc-2026-the-world-needs-more-play (2026-09-11)
- **Gameplay video on Home**: up to +47% quality plays (Standout Games tests) and "up to +39%" playtime for RFY games
  with an uploaded video (May–July 2026 tests); must show real gameplay.
  https://devforum.roblox.com/t/how-we-are-improving-home-this-year/4502571 (2026-03-09, upd. 2026-07-29)
- **Impressions are counted differently from 2026-10-12** (PTR reads a little lower); compare across that date with care.
  https://devforum.roblox.com/t/improved-discovery-measurement-in-creator-analytics/4930122 (2026-10-12)
- **Benchmarks in Creator Analytics** compare against similar games (else genre, else all), showing the 50th–90th
  percentile band; similar-game benchmarks need ≥100 DAU. Benchmarked: retention, session time, ARPPU, ARPDAU,
  conversion, PTR. The only official D1 figure is the docs' illustrative example: median 12.11%, top decile 18.73%+.
  https://create.roblox.com/docs/production/analytics/analytics-dashboard (undated);
  https://create.roblox.com/docs/cloud/guides/analytics/benchmarks (undated)
- "More than 90% of Roblox traffic comes from the homepage"; "co-play sessions are typically 1.9 times longer than solo
  sessions" (Q2 2024). https://about.roblox.com/newsroom/2025/03/unveiling-future-creation-native-3d-generation-collaborative-studio-tools-economy-expansion (2025-03-17)

## 2. Onboarding, sessions, retention features

- **Onboarding** is judged by D1 and three goals: teach the essentials, get to the fun quickly, leave players wanting
  more. "It is critical that players understand both what they are expected to do and why they should do it." Low early
  XP thresholds, starter items or currency, visible short/mid/long-term goals; A/B test steps with Experiments.
  https://create.roblox.com/docs/production/game-design/onboarding (undated)
- **Time to fun: "ideally in 5 minutes or less."** D1 depends on core loop, short onboarding and performance; D7 on
  progression; D30 on updates and social systems (trading, guilds, PvP, leaderboards). Small updates "every 2-4 weeks",
  bigger features every 2–3 months. https://create.roblox.com/docs/production/analytics/retention (undated);
  https://create.roblox.com/docs/production/analytics/engagement (undated)
- **Log onboarding steps** with `AnalyticsService:LogOnboardingFunnelStepEvent` to see where new players drop.
  https://create.roblox.com/docs/production/analytics/funnel-events (undated)
- **Design for Roblox:** "Most users play Roblox on mobile devices"; single-player games "often find it harder to build and
  retain an audience"; don't make private servers "prohibitively expensive"; older players "are more likely to convert
  from tourist to local." https://create.roblox.com/docs/production/game-design/design-for-roblox (undated)
- **Update cadence:** "A weekly cadence for updates is ideal. At the bare minimum, aim for monthly updates."
  https://create.roblox.com/docs/production/monetization (undated); live events:
  https://create.roblox.com/docs/production/game-design/liveops-essentials (undated)
- **Daily rewards:** Roblox's Engagement Rewards feature package does daily, streak and time-played rewards. No official
  uplift number. https://create.roblox.com/docs/resources/feature-packages/engagement-rewards (undated)
- **Experience notifications:** opted-in 13+ only; at most one per day per experience; the opt-in prompt shows at most once
  per 30 days; no dark patterns (fake time pressure, bait-and-switch); never require notifications. Personalise and
  prompt an immediate action. https://create.roblox.com/docs/production/promotion/experience-notifications (undated)
- **Experience Events:** "Notify Me" RSVPs; the Trending Events sort needs ≥1,000 RSVPs and a start in the last 7 days.
  https://create.roblox.com/docs/production/promotion/experience-events (undated)
- **Social:** the referral system (`ReferredByPlayerId`) rewards inviter and invitee, with anti-abuse cooldowns; add invite
  prompts and private servers to raise co-play (reserved-server play counts as intentional co-play).
  https://create.roblox.com/docs/production/promotion/referral-system (undated);
  https://devforum.roblox.com/t/boost-your-discovery-with-the-improved-recommended-for-you-algorithm-and-analytics-for-creators/3587441 (2025-03-31)
- **Creator Rewards** pay for being among the first three games an Active Spender plays for 10+ minutes a day, and 35% of
  a new or returning player's first $100 of purchases (needs 100+ average DAU). It replaced engagement payouts because
  "long, passive, or AFK sessions could capture a disproportionate share." Design takeaway: being someone's daily habit
  and bringing new players pays; AFK time doesn't. https://create.roblox.com/docs/creator-rewards (undated);
  https://devforum.roblox.com/t/introducing-creator-rewards-earn-more-by-growing-the-community/3777628 (2025-06-24)

## 3. Monetization guidance and rules

- **Passes** are one-time, permanent; **developer products** repeatable (currency, potions), granted only via
  `ProcessReceipt`, priced 1 to 1 billion Robux. **Subscriptions** monthly: Robux-priced (min 49, 70% to creator) or
  local-currency tiers $2.99–$14.99; no mutually exclusive tiers, honour the full term, no extra tasks to unlock paid
  benefits. Selling passes/products in other games was disabled 2026-05-30. `RankProductsAsync` /
  `RecommendTopProductsAsync` personalise the store order.
  https://create.roblox.com/docs/production/monetization/developer-products ; …/subscriptions ; …/passes (undated)
- **Pass free trials** (all players from 2026-12-02): one session, at least an hour; check `GetPassOwnershipAsync(...).Owned`
  before granting anything permanent. https://devforum.roblox.com/t/introducing-pass-free-trials/4995943 (2026-11-18)
- **Tourists vs locals:** tourists want immediate effects; locals "are more interested in items with long term benefits"
  (season passes). Welcome offers for first-time buyers, consumables plus durables, a range of price points, seasonal
  items; season passes with a free and a premium track that state "exactly how much time remains."
  https://create.roblox.com/docs/production/monetization ; …/analytics/monetization ;
  https://create.roblox.com/docs/production/game-design/monetization-foundations (undated)
- **Managed Pricing / price optimization** tests prices on small groups for ~3 weeks, at least every 90 days, applying a
  price "only if it results in positive incremental total revenue"; needs ~60,000 transactions in 30 days; prices
  hard-coded in scripts are excluded (read prices with `GetProductInfoAsync`).
  https://create.roblox.com/docs/production/monetization/price-optimization (undated);
  https://devforum.roblox.com/t/managed-pricing-one-system-for-better-pricing-and-earnings-growth/4684738 (2026-06-15)
- **Regional pricing:** up to 70% off by region; on by default for passes since 2026-03-30; opt-in for products (use
  `GetUsersPriceLevelsAsync` to block cross-region trading arbitrage).
  https://create.roblox.com/docs/production/monetization/regional-pricing (undated)
- **Roblox Plus** (from 2026-04-30): subscribers get 10–20% off, paid by Roblox, so the creator earns the same; up to 750
  Robux per Plus sign-up via `PromptRobloxSubscriptionPurchase`. Show prices from `GetProductInfoAsync`.
  https://create.roblox.com/docs/production/monetization/roblox-plus (undated)
- **Presentation rules:** "Users must never be misled, confused, or pressured into purchases in ways they did not
  intend." No always-on discounts, very short "sales", false scarcity, or resetting countdowns. Prefer "View Item" over
  "GET IT NOW". Check PolicyService for subscriptions, commerce, paid random items, trading, immersive ads.
  https://create.roblox.com/docs/production/monetization (undated)
- **Paid random items:** every outcome with numerical odds summing to 100%, shown before purchase (including via keys or
  tickets); luck boosts and pity must show their effect numerically; no outcome where the payment is simply lost; honour
  `ArePaidRandomItemsRestricted` and `IsPaidItemTradingAllowed`. Breaking it means removal and suspension.
  https://create.roblox.com/docs/production/monetization/paid-random-items (undated);
  https://devforum.roblox.com/t/clarifying-requirements-for-paid-random-items/4654622 (2026-05-26)
- **Community Standards** ban misleading metadata used for discovery or monetization, simulated gambling and Robux
  giveaways; donation buttons only if it's clear nothing is received. https://about.roblox.com/community-standards
- **Under 13:** no rewarded ad formats; give the item before the ad instead.
  https://devforum.roblox.com/t/new-advertising-policies-standards/4527365 (2026-03-20).
  Roblox Kids (5–8) sees only Minimal/Mild; Roblox Select (9–15) also Moderate; reaching under-16s needs a minimum of
  plays from highly engaged players (the number has changed several times: check the doc).
  https://create.roblox.com/docs/production/publishing/kids-and-select (undated)

## 4. The few official numbers

| Metric | Number | Source |
| --- | --- | --- |
| Price optimization uplift | ~4% average and median; Slap Battles 15%+ | Managed Pricing post (2026-06-15); https://about.roblox.com/newsroom/2025/04/roblox-launches-regional-pricing-for-in-experience-items (2025-04-22) |
| Regional pricing, top 2,500 games, 2025 | +4–10% Robux spend; +1–6% players and playtime; +43–52% pass purchases in discounted regions | https://devforum.roblox.com/t/enabling-regional-prices-for-all-passes-to-grow-your-global-audience/4471199 (2026-03-05) |
| New games breaking through | 28% of the top 100 by hours and 33% of the top 1,000 launched in the preceding 90 days (Aug 2026) | https://devforum.roblox.com/t/rdc26-what-we-announced/4865880 (2026-09-11) |
| D1 retention | 12.11% median, 18.73% top decile (the docs' illustrative example, not a genre benchmark) | analytics-dashboard doc |
| Time to fun | ≤ 5 minutes | retention and engagement docs |
| Update cadence | weekly ideal, monthly minimum | monetization doc |
| Co-play | sessions ~1.9× longer than solo (Q2 2024) | newsroom 2025-03-17 |
