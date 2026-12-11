---
name: game-study
description: "Study live Roblox games (or a whole genre) before designing or changing ours: their UI, core loop, progression, store and updates, from public data, videos, wikis and open-source code, written up as a dated study with ideas for us."
when_to_use: "When asked how another game does something, to research a genre, competitors or the charts, to find what sells or what players see, to borrow a UI or mechanic idea, to find open-source Roblox code for a mechanic, or before pitching a new game."
---

# Studying live games

Everything here is public: Roblox's web APIs (no login), YouTube, Fandom wikis, GitHub. The tools are `npm run research -- …` (tools/research.mjs, its header lists every command) and, when the agent has one, a video tool such as nametag's `watch_video`. Output goes to `research/<game-slug>/`: snapshots and studies are committed; downloaded media, videos and cloned repos are git-ignored (other people's work, kept for reference).

## Ground rules
- **Study patterns, build our own.** Never copy another game's assets, art, sounds, names or closed code into a game here. Take the idea (a layout, a loop, a price ladder), then build it with the kit and our own look.
- **Open-source code: the licence decides.** MIT, Apache, BSD: reuse with the licence and credit kept (`.claude/skills/_licenses/README.md` style). GPL, AGPL, or no licence: read for ideas only. Never clone or run exploit, macro, autofarm or "get all gamepasses" scripts (`repos` searches Luau code by default to keep them out).
- **Date everything.** Games change weekly: every number is a snapshot, every finding says when and where it was seen (a file and a time, or the API snapshot's date). Mark event-only content as such.
- **Observed vs inferred.** Write what a frame, page or number shows; mark guesses as guesses. Creator overlays (facecams, avatars, subscribe buttons) are not game UI: confirm UI on a second video or the game's own screenshots.

## Workflow

0. **Know the baseline.** Open the newest `research/benchmarks/` file (or run `research benchmark [--genre <text>]` if none is under 30 days old): store sizes, price points, pass kinds, badge funnels and update cadence across the top charts. Compare each game you study against it, and judge what you find with the `roblox-game-design` skill.
1. **Pick the games.** `research charts` lists the discover charts; `research charts top-trending --genre <text>` (or `up-and-coming`, `top-playing-now`, `top-revisited`) gives the leaders with players, visits, like ratio and age; `research search <name>` finds one by name.
2. **Snapshot each game.** `research game "<name>" --icons` writes `game-<date>.md` (stats, the description, which is often the update log, every pass and developer product with prices and dates, badges with award counts, a content timeline by month) plus its screenshots, icon and store icons. Read it for:
   - the store: permanent passes vs consumable products, the price ladder (cheapest first purchase, the whale tier), bundles and seasonal items, what was added recently;
   - the badge funnel: badges sorted by awards show where players drop off (Newbie 67.8M → Pro 16.2M says about 1 in 4 who beat a first tower beats a harder one);
   - momentum: `research track <games…>` appends players and visits to `research/tracking.csv`; run it over days.
3. **Watch it played.** `research videos search "<game> <topic>"` (newest first; `--relevant` for the usual ranking). For a quick look, a video tool if your agent has one (nametag's `watch_video` gives stills and a transcript). For a real study, `research videos grab <id> --game <slug> --every 10 --at 1:23,4:56`: 4×4 contact sheets (tile k at start + k × every), stills at the moments you name, and a transcript. Read the transcript first, then the sheets, then pull stills of each UI state (HUD, shop open, rewards, menus, death, win). 3–6 videos from different channels.
4. **Read the wiki.** `research wiki <fandom-subdomain> --categories`, then `--game <slug> --category <name>` for mechanics, currencies, items, updates. Fan-edited: check numbers against videos.
5. **Find open-source implementations** of a mechanic: `research repos "<topic>"`, then `--clone owner/name` to read one (licence first).
6. **Analyse each area** with `.claude/skills/game-research/references/analysis_checklists.md`:
   - **UI**: map the HUD (what's always on screen, where, how big, what's contextual), the menus and how they open, colours and fonts, button count, the touch layout. Measure from stills (positions as fractions of the screen).
   - **Loop**: a session minute by minute; what the player does, sees and earns; the first 60 seconds.
   - **Progression**: currencies, levels, unlocks, gates, the badge funnel.
   - **Store**: the price ladder, passes vs products, what's sold for the moment (power-ups, skips) vs forever.
   - **Retention and social**: rounds, events, codes, daily rewards, what's shared with other players.
7. **Write the study** to `research/<slug>/study.md`: dated sources at the top; findings per area, each with its file and time; for each UI pattern worth taking, a spec in kit terms (Ui pieces, position and size for the 1100×620 design canvas, colours, behaviour); then **What this means for us**: ideas, not decisions, each with effort and the game it would fit.
8. **Adopt** what Michele picks: build it with the kit, test it like any feature (`npm run device` for UI), and credit the inspiration in the code's header comment ("after Tower of Hell's height meter").

## Tools

| Need | Command |
|---|---|
| Charts, genre leaders | `research charts [sort] [--genre x] [--limit n]` |
| What the top games charge, sell, badge and update | `research benchmark [--genre x] [--per 15] [--sorts a,b]` |
| One game's facts, store, badges, media | `research game <name/id/url> [--icons]` |
| Players over time | `research track <games…>` |
| Find a game | `research search <name>` |
| Videos | `research videos search "<q>"`, `research videos grab <id> --game <slug>`, or a video tool your agent has |
| Wiki | `research wiki <sub> --categories`, `--game <slug> --category <c>` |
| Open-source code | `research repos "<topic>" [--any] [--clone owner/name]` |

The older `game-research` skill (from claude-roblox-gamedev-kit) describes a deeper, Python-based pipeline (style studies, image similarity); its checklists in `references/` apply here too.
