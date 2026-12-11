# Gameplay craft: loops, feel, first minutes, sessions, playtesting (compiled 2026-12-11)

From established designers' writing, GDC talks, Game Developer articles, shipped source code and Roblox's Creator Hub.
Labels: **[Evidence]** measured data or shipped code; **[Practitioner]** a named designer's or studio's advice;
**[Inference]** our application to Roblox, not sourced. Where only secondary coverage was read, it says so.

## 1. Core loop

- **Skill atoms** [Practitioner]: every verb is an atom: act → the game updates → it shows the change → the player's
  mental model updates. Atoms chain; "burnout" is a skill that stops leading anywhere, and early burnout cuts off
  everything after it. Don't teach what Roblox players already know (WASD, jump). Track each atom as first used /
  mastered; atoms players stop using are burnout points. Daniel Cook, "The Chemistry of Game Design", Game Developer,
  2007-07-19, https://www.gamedeveloper.com/design/the-chemistry-of-game-design
- **Loops vs arcs** [Practitioner]: a loop (model → act → feedback → update) gains value with repetition; an arc is
  authored content consumed once (a "content treadmill"). Loops nest: moment-to-moment, session, long-term. Build the
  replayable loop first, layer arcs (events, zones) on top. Daniel Cook, "Loops and Arcs", Lostgarden, 2012-04-30,
  https://lostgarden.com/2012/04/30/loops-and-arcs/ — Roblox's framing: minute-to-minute interaction, the most-repeated
  actions, and a progression engine; "Without a progression system, a game becomes repetitive, boring, and shallow."
  https://create.roblox.com/docs/production/game-design/core-loops
- **Fun is learning patterns; boredom is when learning stops** [Practitioner]: Raph Koster, *A Theory of Fun for Game
  Design*, 2004/2013, https://www.oreilly.com/library/view/theory-of-fun/9781449363208/ ; Leigh Alexander, "Raph
  Koster's Theory of Fun, ten years on", Game Developer, 2012-10-09,
  https://www.gamedeveloper.com/design/raph-koster-s-theory-of-fun-ten-years-on . [Inference] a new twist on an existing
  verb every 2–5 minutes of play.
- **Flow** [Practitioner, peer-reviewed venue]: match challenge to ability; players' flow zones differ and "most games
  offer only a single narrow, static experience"; "embed choices inside the core activities so the Flow is never
  interrupted." → an easy and a hard route through the same obby stage, optional hard stages, a choice of zone to grind;
  no difficulty menu. Jenova Chen, "Flow in Games (and Everything Else)", CACM 50(4), 2007-04,
  https://cacm.acm.org/magazines/2007/4/5692-flow-in-games-and-everything-else/fulltext
- **Teach a mechanic in four beats** [Practitioner]: introduce it safely, develop it, twist it, conclude (Nintendo's 3D
  Mario, after Koichi Hayashida's kishōtenketsu). A moving platform: over solid ground → over a kill brick → now it
  rotates → a celebratory final jump. Secondary coverage of Mark Brown's GMTK video: Engadget, 2015-03-17,
  https://www.engadget.com/2015/03/17/super-mario-3d-world-design/
- **Fair failure, "one more try"** [Practitioner]: difficulty ≈ chance of dying × cost of dying; keep the cost near zero:
  instant respawn, short sections ("small enough for the player to see his or her goal"), no lives, and "the player
  should always feel good about completing something hard." → low `Players.RespawnTime`, respawn at the latest
  checkpoint, the next checkpoint visible from the current one, celebrate every stage. Edmund McMillen, "Super Meat
  Boy's McMillen Explains 'Why So Hard?'", Game Developer, 2010-04-21,
  https://www.gamedeveloper.com/game-platforms/-i-super-meat-boy-i-s-mcmillen-explains-why-so-hard-

## 2. Game feel and juice

- **Game feel** [Practitioner]: "the tactile sensation of manipulating a digital agent": input, response, context,
  polish, metaphor, rules. Context: pick a standard unit (the comfortable jump gap) and build spaces from multiples of
  it; polish only with effects that convey physical properties. Steve Swink, "Game Feel: The Secret Ingredient", Game
  Developer, 2007-11-23, https://www.gamedeveloper.com/design/game-feel-the-secret-ingredient ; *Game Feel*, 2009.
  (In bloxkit the unit is in CLAUDE.md: default movement clears ~8.5 studs flat; keep gaps ≤ 6.5.)
- **Juice** [Practitioner]: big output for small input, layered one tweak at a time (Nijman's ~30 tweaks on a dull
  shooter: screenshake, knockback, impact effects). Every player action gets at least one visual and one sound: pop +
  burst on collect, a floating "+N", a camera nudge on a big landing, a scale-punch on buttons. Keep it tied to what the
  game is about. Alex Wawro on Jan Willem Nijman's "The Art of Screenshake", Game Developer, 2014-01-02,
  https://www.gamedeveloper.com/design/vlambeer-co-founder-shares-advice-on-building-better-action-games ; Martin
  Jonasson & Petri Purho, "Juice It or Lose It", GDC Europe 2012, https://gdcvault.com/play/1016487/Juice-It-or-Lose
  (both read via coverage). Bloxkit: `KitClient.Fx` (burst, confetti, sound), `Ui.pop`.
- **Hit-stop** [Practitioner, fan translation]: freeze attacker and victim for the same short time on impact, scaled
  with hit strength and capped; shake during the freeze; keep hurtboxes still; shorter in multiplayer. On Roblox: pause
  the attacker's animation track locally for a few frames plus a camera shake; never pause the server. Masahiro Sakurai,
  Famitsu column 490–491, tr. Source Gaming, 2015-11-11,
  https://sourcegaming.info/2015/11/11/thoughts-on-hitstop-sakurais-famitsu-column-vol-490-1/
- **Forgiving controls (Celeste)**: coyote time `JumpGraceTime = 0.1f` [Evidence: shipped code]; half gravity near the
  jump's peak while jump is held [Evidence]; variable jump `VarJumpTime = 0.2f` [Evidence]; jump buffering, corner
  correction, wider wall-jump windows [Practitioner]. Maddy Thorson & Noel Berry, Celeste `Player.cs`,
  https://github.com/NoelFB/Celeste/blob/master/Source/Player/Player.cs ; Maddy Thorson, "Celeste & Forgiveness", 2020,
  https://maddymakesgames.com/articles/celeste_and_forgiveness/index.html .
  On Roblox [Inference]: the default Humanoid has none of these. Coyote time: note when `StateChanged` enters `Freefall`
  without a jump, allow `ChangeState(Jumping)` for 0.1 s. Buffering: keep an in-air jump press and fire it on `Landed`
  if under ~0.1 s old. Kill bricks' hitboxes a little smaller than they look; checkpoints and pickups a little larger.
  These matter most on touch screens.

## 3. The first minutes

- **The 30-second rule** [Practitioner, a top Roblox studio]: impress and start retaining within 30 s; no cinematic
  intros or text tutorials; most top Roblox games have no tutorial (players learn from others), so if there is one it
  must feel like play; follow genre conventions (step on a button → earn → buy more needs no explaining); a reward in
  the first 30 s, then every 5–15 minutes; let players keep their own avatar; build social experiences, not just games.
  Taylor Field-Draper (Gamefam), "The 30-Second 'Roblox' Rule", GDC 2024, https://gdcvault.com/play/1034302/The-30-Second-Roblox-Rule
  (details via Shun Kubota's write-up, Mogura VR, 2024-04-15, https://www.moguravr.com/?p=249800)
- **Teach by doing, with visuals** [Platform owner]: visual cues (a bouncing arrow, sparkles, a glowing trail to the
  goal), contextual tutorials triggered by play, timed hints only for players who are stuck. Text is the weakest.
  Roblox's example: most players press the button within 10 s, so a highlight appears at 11 s for the rest; A/B a 5 s
  vs 10 s hint delay. → a `Beam` trail to the first objective; highlight the one button that matters; a hint after N
  seconds without the target action. https://create.roblox.com/docs/production/game-design/onboarding-techniques
- **Early wins** [Platform owner]: low early level thresholds, enough starter currency, short/mid/long-term goals on
  screen, onboarding ends on a designed "moment of joy", teach *what* and *why*.
  https://create.roblox.com/docs/production/game-design/onboarding
- **What Roblox players expect** [Platform owner]: games are easy to leave, so fast-to-fun wins; most play on phones;
  sensitive to friction and load times; many younger players avoid reading and prefer exploring and socialising to
  competing; "Many users treat Roblox as a place to hang out with their friends"; streamers bring players.
  https://create.roblox.com/docs/production/game-design/design-for-roblox

## 4. Sessions

- **Social first** [Evidence: studio data]: Voldex: "a third of our returning players are just socializing"; daily
  core-action completion among returners 66% (Driving Empire) and 55% (Dungeon Quest). → a lobby or plaza where players
  see each other, emote and show progress; friends can join and team up. Bryant Francis, Game Developer, 2024-05-01,
  https://www.gamedeveloper.com/design/roblox-devs-say-socialization-is-what-makes-the-creator-led-sandbox-tick
- **Social proof** [Practitioner]: communities around trading, leaderboards and roles; visibility motivates. → an
  in-world leaderboard in the lobby, rare items visible on avatars, podiums after rounds. (Field-Draper, above.)
  Bloxkit: `KitClient.RaceMeter` shows everyone's progress.
- **Rounds** [Practitioner, published by Roblox]: Dress to Impress: podium (top 3–4) gives rounds structure; a 5-minute
  intermission. Michael's Zombies: long waves didn't suit casual players, so faster minigames and an optional area for
  friends. → short rounds, intermission in a social lobby, a podium and a spectate camera so the eliminated stay.
  https://devforum.roblox.com/t/behind-the-games-midnight-racing-tokyo-dress-to-impress-and-michael's-zombies/3131289 (2024-08-23)
- **Persistent progress and offline growth** [Practitioner]: AFK and offline progress bring casual players back ("you
  return and your plants have grown bigger"), with weekly updates. → save progress, accrue some value offline, show
  "while you were away". Dean Takahashi, "How Grow a Garden took off on Roblox", GamesBeat, 2025-09-07,
  https://gamesbeat.com/janzen-madsen-interview/ (Note Roblox's Creator Rewards pay for engaged play, not AFK time:
  `roblox-official.md` §2.)
- **Number-go-up pacing** [Practitioner, with formulas]: `cost_next = cost_base × rate^owned` (AdVenture Capitalist's
  Lemonade Stand rate 1.07); production grows linearly, so costs make a wall; milestone multipliers at 25/50 owned make
  purchase spikes; prestige (rebirth) resets to go further; retune so different generators lead at different stages.
  Anthony Pecorella, "The Math of Idle Games, Part I", Game Developer, 2016-10-13,
  https://www.gamedeveloper.com/design/the-math-of-idle-games-part-i . Bloxkit: `KitServer.Economy`, and the
  `roblox-simulator-economy` skill's calculator.
- **Obby craft** [Inference on sourced principles]: the death cost is the ground re-covered, so a checkpoint after every
  distinct challenge; each section introduces → develops → twists → concludes one obstacle type; after each hard part a
  short easy run or a view (Jesse Schell's interest curve, *The Art of Game Design*, 3rd ed. 2019, lens #61, read via
  summaries). Playtest the respawn timer and location: https://create.roblox.com/docs/production/game-design/prototyping .
  Tower of Hell is the known exception (no checkpoints, a round timer), per fan wikis only: see
  `research/tower-of-hell/study.md`.

## 5. Playtesting

- **Designs are hypotheses** [Practitioner]: Valve playtests for fun, "Not bug testing / Not game balancing /
  DEFINITELY not focus testing": watch "what people do — not what they say"; think-aloud for "why"; Q&A is biased
  ("People don't know why they do what they do"); stats such as death heatmaps, remembering averages hide extremes.
  Mike Ambinder, GDC 2009, https://cdn.fastly.steamstatic.com/apps/valve/2009/GDC2009_ValvesApproachToPlaytesting.pdf
- **Watch silently, test weekly, start early** [Practitioner]: no hints from observers; ignore players' fixes but believe
  their problems; Portal tested almost weekly; placeholder art is fine; "players don't learn when stressed", "players
  don't look up." Mark Brown, "Valve's Secret Weapon", GMTK, 2023-05-24, https://gmtk.substack.com/p/valves-secret-weapon ;
  "Playtesters aren't idiots, it's you": Chet Faliszek via Chris Remo, Game Developer, 2008-08-07,
  https://www.gamedeveloper.com/game-platforms/valve-s-faliszek-playtesters-aren-t-idiots-it-s-you
- **Funnels and A/B tests on Roblox** [Platform]: `AnalyticsService:LogOnboardingFunnelStepEvent` (server only, published
  games); onboarding "is likely where you lose the majority of your users"; recurring funnels for rounds and shop
  flows; Experiments for A/B; Configs to tune live. https://create.roblox.com/docs/production/analytics/funnel-events .
  [Inference] each obby stage and each first-session step is a funnel step; also log deaths per checkpoint and time per
  stage; plus weekly silent sessions with 3–5 people on phones.

## Gaps

No primary source for obby checkpoint spacing in numbers, Tower of Hell's or Pet Simulator's design rationale, or an
RDC session on obbies or simulators. Read only via coverage: Nijman's and Jonasson/Purho's full lists, Mark Brown's
videos, Schell's lens, Field-Draper's talk. Celeste's buffer length isn't in the released code (coyote time is).
