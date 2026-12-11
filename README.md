# bloxkit

Make Roblox games with AI coding agents (Claude Code, Codex, Cursor, Copilot, Gemini CLI…): each game's code and map live here as Luau files, and small tools push them into Roblox Studio, build the map, and playtest it through Studio's built-in MCP server. No plugins to install.

No real games yet. `games/` holds two **test games** that exercise the kit and the tools end to end; they're for proving things work, not for release:

- **Blox Tower** (`games/tower`), an obby test: moving platforms, spinners, vanishing glass, bounce pads, coins, a shop, a Robux skip, saved progress, generated models and zone music.
- **Blox Miner** (`games/miner`), a simulator test: ores, a backpack, a sell pad, upgrades, gated zones, a VIP pass, a daily reward, a first-minute guide and the flashy UI.

When a real game starts, it gets its own folder in `games/` and its own place.

## Setup

1. Roblox Studio, with the game's place open.
2. In Studio: **Assistant → … → Manage MCP Servers → Enable Studio as MCP server**. The tools connect to it themselves; to give your agent Studio's tools directly too, see "Setting up an agent" in `AGENTS.md`.
3. Node 22+. No npm packages needed. `npm run setup` downloads luau-lsp for the static check.
4. To save progress while testing in Studio: **Game Settings → Security → Enable Studio Access to API Services**.

## Use

```sh
npm run setup                                # once: luau-lsp and Roblox's types, for npm run check
npm run check                                # static check of the kit and every game (no Studio)
npm test                                     # the kit's specs and a sync round trip, inside Studio
npm run test:tools                           # the Node tools' own tests
npm run models -- games/tower                # generate the game's new models (once; kept in kit/models.json for every game)
npm run build -- games/tower --shot          # push the code into Studio and build the map
npm run playtest -- --tests games/tower       # every check in games/tower/tests, in a real playtest
npm run build -- games/tower --save "note"   # save the place (never publishes)
npm run device -- "Galaxy A16" iPad "Xbox One" # the HUD on simulated devices, checked and screenshotted
npm run verify -- games/tower                # every layer above in order, with a PASS/FAIL table: the definition of done
npm run new -- <game> --blank                # start a new game (or --from <game> to copy one)
npm run studio -- list                       # every Studio MCP tool
npm run research -- charts top-trending --genre obby   # study live games: charts, game, videos, wiki, repos
npm run research -- benchmark                # store prices, badges and update cadence across the top charts
npm run launch -- games/<game>               # is it ready to publish? (page, store, thumbnails, funnel, key)
npm run thumbnails -- games/<game>           # candidate 16:9 thumbnails and an icon from the built map
npm run stats -- games/<game> [--funnel]     # a live game's analytics against similar games, and what to fix first
```

Then press Play in Studio. `AGENTS.md` has the whole workflow and conventions, for any agent (`CLAUDE.md` points to it).

## What's here

- `.claude/skills/`: Roblox skills, plain markdown any agent can read (indexed in `AGENTS.md`), from [roblox-brain](https://github.com/TabooHarmony/roblox-brain) (MIT), [awesome-gamedev-agent-skills](https://github.com/gamedev-skills/awesome-gamedev-agent-skills) (Apache-2.0) and [claude-roblox-gamedev-kit](https://github.com/0CE4NS/claude-roblox-gamedev-kit) (MIT).
- `docs/`: the guides (game.json format, the brief for agents, lessons) and `genres/`, what each kind of game needs.
- `games/`: one folder per game, laid out in Rojo's format, so `rojo serve games/<game>` works too.
- `kit/`: the kit (saves, purchases, sessions, UI and effects, motion, the obby pieces…) with its specs, and `models.json`, the generated-model library every game shares.
- `research/`: studies of live Roblox games (stats, store, badges, screenshots, video sheets, wiki pages), chart benchmarks and what we took from them; `tools/research.mjs` makes them, the `game-study` skill is the workflow.
- `tools/`: the Studio MCP client, the sync, build, playtest, device, verify and research scripts, and the check's settings.
