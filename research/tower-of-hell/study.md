# Tower of Hell: study, December 2026

The biggest tower obby (29.6 billion visits since 2018, ~9,400 playing on a Wednesday in December), studied for Blox Tower.

**Sources** (all 2026-12-10):
- API snapshot: `game-2026-12-10.md` and `snapshot-2026-12-10.json` (stats, 8 passes, 22 developer products, 9 badges), media in `media/2026-12-10/` (3 store screenshots, icon, store and badge icons).
- Video: MoodyToo, "The Most CHAOTIC Tower Of Hell With FRIENDS!" (ZY0gEKQbjWQ, 15:23, 5.6M views): `videos/ZY0gEKQbjWQ/` (sheets every 20 s, stills at 1:00 and 4:30, transcript). Creator overlays (facecam avatars, subscribe) ignored.
- Wiki: tower-of-hell.fandom.com, Gameplay category (7 pages: coins, effects, gears, heightmeter, levels, mutators, settings) in `wiki/`.

## Loop (observed in the video; wiki)
- **Rounds, not a fixed course.** Everyone in the server climbs the same randomly built tower against one timer (8–10 minutes, sheet 1: the timer at 9:42 → 6:29 across a run). When it hits zero, a new tower is generated. No checkpoints: a fall sends you to the bottom of the current tower (the "FALL!" banner, sheet 2 at ~6:00).
- **Towers are stacks of hand-made sections** (wiki: 478 pages in Sections; categories by difficulty, length and type: Killpart, Conveyor, Spinners, Ice, Phantom…). Noob towers are 6 sections, Pro towers 12 (wiki, gears).
- **Coins per section** since a 2020 update (wiki, coins), and per tower (up to 100 on Noob, 250 on Pro).
- **Levels and skill points** for time played; the skill tree upgrades gears (wiki, levels).

## UI (stills 1:00, 4:30; sheets; store screenshots)
Very little on screen, all at the edges, the centre left for the climb:
- **Top centre: the round timer**, large (≈ 7% of screen height), with the active mutators as small icons under it.
- **Right edge: the height meter** (wiki, heightmeter): a thin vertical bar the height of the screen, coloured in segments (one per section, in its colour), with every player's avatar headshot at their height. You always see who's ahead and by how much.
- **Top right: the player list** with levels.
- **Bottom left: Shop** (icon button) with the coin count beside it.
- **Bottom centre: Level N** and "N Skill Points unspent".
- **Bottom right: the current section's name** ("Boss Battle ▶", "Diamond Skies").
- **Moments**: a big tilted comic-style "FALL!" when you drop; "LOST" painted at the bottom.
- **Shop panel** (sheet 2, ~2:37): a compact panel with tabs (Shop, Effects, Settings, Credits) and a grid of square icon tiles with prices (High Speed, Invisibility, Low Gravity, Fog, Negative, Lengthen, Extra Time, Double Jump, Bunny Hop, Checkpoints, Double Coins).

## Progression (badges, wiki)
Badge funnel: **Newbie (beat a first tower) 67.8M → Pro 16.2M**: about 1 in 4 players who finish a tower go on to beat a Pro one. The second most awarded badge is a "Secret" (94.5M), so finding things pays.

## Store (API snapshot)
- **8 passes, only 3 for sale**: Double Coins (R$195, since 2018), seasonal bundles (Peppermint Coils R$120, Snowed In Bundle R$480, both added 2026-12-02). Earlier seasonal bundles (Summer, Halloween) are off sale: **seasonal passes rotate**.
- **22 developer products, mostly cheap round power-ups at R$9–20**: Invisibility (R$9, "turns everyone invisible"), Double Jump (R$15, "lets everyone jump twice"), Hourglass (R$15, stops time), Checkpoints (R$11), Hook, Bunny Hop. Several affect **everyone in the server**, which makes a purchase a social event.
- Coin packs (R$25–350), memberships (one week R$35, one month R$120: buy gears and mutators with coins), and since 2026-06 an "effect stock" (Common R$15 → Legendary R$200, Blue Halo R$1,200): cosmetics sold directly, alongside the random crates, for regions that restrict loot boxes (wiki, effects).

## What this means for us (ideas, not decisions)
For Blox Tower (`games/tower`), roughly by value for effort:
1. **A height meter** on the right edge with every player's headshot at their stage: cheap, and it makes a solo obby feel like a race. *Small.* (Being built as the kit's first adopted pattern.)
2. **Server-wide power-ups as cheap developer products** (R$9–20): "everyone gets double jump this round" turns a purchase into something the whole server sees and thanks you for. Needs rounds, or a timed buff. *Medium.*
3. **A "FALL!" moment**: a big comic word on death sells the fall as a joke instead of a punishment. *Small.*
4. **The section name bottom right**: names give stages personality and something to talk about. *Small* (zone and stage names exist).
5. **Rounds with a timer and a regenerated tower**: Blox Tower already builds from a seed, so a new seed per round is within reach; it changes the game from "finish once" to "come back for new towers". *Large*, a design change: pitch it first.
6. **Seasonal passes that rotate** (a winter trail now), and cosmetics sold directly rather than in crates. *Small to medium.*
