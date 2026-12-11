# bloxkit

Roblox games made with AI coding agents: a game's code and map live here as files, and the tools push them into Roblox Studio, build the map, and playtest it through Studio's built-in MCP server.

This file is the guide for every agent (Codex, Cursor, Copilot, Gemini CLI, Claude Code, Aider…): `CLAUDE.md` only points here. Nothing below needs a particular agent: the tools are plain `npm run` scripts, the skills are markdown files, and the checks print PASS or FAIL.

## Layout

- `games/<game>/`: one game. `games/tower` and `games/miner` are **test games**, not real ones: they exist to exercise the kit and tools (their checks are part of `npm run verify`), so change them freely to test something, and never treat their design as a decision. A real game gets its own folder and place. `game.json` (pitch, loop, systems, data; format in `docs/format.md`), `default.project.json` (where each folder goes in Studio, Rojo's format), `src/server/` (ServerScriptService.Game), `src/client/` (StarterPlayerScripts.Game), `src/shared/` (ReplicatedStorage.Game, with `Config.luau`, the game's numbers), `tests/` (playtest checks: Luau that returns `PASS …` or `FAIL …`).
- `kit/`: the kit every game uses, and `kit/models.json`, every generated model (Roblox mesh and texture asset ids plus the prompt that made it), shared by all games. `kit/shared/` → ReplicatedStorage.Kit (`Net` remotes, `Signal`, `Tags`, `Theme`, `Numbers` big-number formatting, `Curves` upgrade value and price for server and client, `Parts` a thing's parts, `Check` helpers for playtest checks); `kit/server/` → ServerScriptService.KitServer (`Session` a player's join and leave: load, attributes, player list, cleanup; `Data` player saves with a session lock, `Receipts` Robux developer products granted once, `Passes` game passes from a live ownership check (trial vs bought), `Daily` a daily reward with a streak, `Funnel` the onboarding funnel in Roblox's analytics, `Economy` upgrade curves and spending, `Behaviors` tag behaviours and `onTouch`, `Build` geometry helpers and `prompt`s, `Models` generated models, `Leaderstats`, `Obby` the obby pieces and `Obby.reach`, the jump physics); `kit/client/` → ReplicatedStorage.KitClient (`Ui` UI from code: `screen` scaled to the device, `modal`, `button`, `toast`, `isTouch`; `Motion` client-side moving parts; `Guide` a line and marker to the next goal and hints for stuck players; `Juice` the flashy layer: 3D button edges, shines, attention wiggles, rainbow edges, coins flying into counters, reward popups with rays; `RaceMeter` everyone's progress on the screen edge; `Fx` bursts, confetti, sounds). Each module's header says how to use it. `kit/tests/`: the kit's specs (`npm test`). **Before writing a helper in a game, look in `kit/`; when two games (or a game's client and server) need the same code, it goes in `kit/` with a spec, never copied.** `npm run test:tools` fails on a function body copied between files.
- `research/<game>/`: studies of live games (`npm run research`, the `game-study` skill): API snapshots (`game-<date>.md`), wiki pages, video notes and a written `study.md` with ideas for us; `research/charts/` and `research/tracking.csv`. Downloaded media, videos and cloned repos are git-ignored.
- `tools/`: `studio.mjs` (talks to Studio's MCP server), `sync.mjs`, `build.mjs`, `models.mjs`, `playtest.mjs`, `device.mjs`, `test.mjs`, `check.mjs`, `new.mjs` (with `templates/blank/`), `setup.sh`, `launch.mjs`, `analytics.mjs` (`npm run stats`), `thumbnails.mjs`, `research.mjs`; `checks/` (client checks any game can run: `ui`, `scene`, `triangles`); `fixtures/` and `tools.test.mjs` (the tools' own tests); `selene.toml` and `stylua.toml` (the linter's and formatter's settings). `kit/kit.project.json` maps the kit and its specs for `npm test`.
- `docs/`: `genres/<genre>/GENRE.md` (a kind of game, obby, simulator, tycoon…: its loop, what's fun, the kit it uses, what to build next), `format.md` (game.json), `system-agent.md` (the brief for agents building one system), `lessons.md` (rules learned from mistakes: read before a task, add after one).
- `.claude/skills/`: the skills, one folder each with a `SKILL.md` (plain markdown: any agent can read them) and sometimes `references/` and `scripts/`. "Skills" below lists them all; licences of the copied ones are in `_licenses/`. The folder is named for Claude Code, which loads them automatically.

## Start here: what to load, what to do, what must pass

Every task in this repo goes through these steps, in order:
1. Find the task's row below. Most requests span several rows, for example "add a VIP pass and make the first minute better" spans prices, the first minutes, UI and game code. Take every row that applies: load all their skills and meet all their "Done when" checks.
2. Load every skill in those rows, plus any other skill the work touches ("Skills" below lists them all; for example `roblox-networking` for remotes or `roblox-input` for controls). Loading a skill means reading `.claude/skills/<name>/SKILL.md` in full, plus any `references/` file it points you to for your task. (Claude Code can load them with its Skill tool; any other agent reads the file.)
3. Read each whole `SKILL.md`, then the docs in the row, then `docs/lessons.md`. Prefer the skills over memory for Roblox APIs.
4. Do the work.
5. Run what the "Done when" column asks.

Your final report has three parts:
- the skills you loaded;
- what you changed;
- the result of each check (paste `npm run verify`'s table when you ran it).

For a pitch or a study, where nothing changed yet, the report is the pitch (or study) itself, followed by the skills and files you used (benchmarks by date) and what you skipped and why.

A step you skipped is reported as skipped, with the reason. It is never left out. "Should work" is not a result.

| Task | Load these skills | Read | Done when |
| --- | --- | --- | --- |
| Pitch or design a game, a feature, a level or an economy | `roblox-game-design`, `game-study`, plus `roblox-simulator-economy` for simulators and tycoons (obbies and the rest have no genre skill). Only these before a pitch: the build rows' skills come after Michele says go | the genre's `GENRE.md`, `research/` for the genre, the latest `research/benchmarks/`, the existing games' `game.json` and the "ideas for us" in every `research/*/study.md` (a request may already be an idea there, or fit an existing game) | the pitch passes the skill's checklist and Michele picked one |
| Prices, passes, products, a shop, offers | `roblox-game-design` (pricing), `roblox-monetization`, `roblox-security`, `roblox-data` | `research/benchmarks/`, `KitServer.Receipts`' header | each price recommended to Michele with its benchmark row (the genre's file when it has 15+ games, otherwise the all-genre one; quote both when they disagree); developer products granted only through `Receipts`; game passes through `KitServer.Passes` (perks from the live check, never saved; `Passes.owns` before anything permanent); ids asked of Michele, never created; `npm run verify` green |
| First minutes, tutorial, daily rewards, retention | `roblox-game-design` (retention), `roblox-ui`, `roblox-analytics` | `docs/lessons.md` (Gameplay); `KitClient.Guide`, `KitServer.Funnel`, `KitServer.Daily` (Blox Miner's `Onboarding.luau` uses all three) | the skill's first-session checklist passes; `npm run verify` green |
| Build a new game (after the pitch is picked) | everything in the rows above that applies, plus `roblox-architecture`, `roblox-studio-mcp` | "Making a game" below, `docs/format.md`, `docs/system-agent.md` | every step of "Making a game"; `npm run verify -- games/<game>` green; driven like a player once |
| Change a game's code or map | the `roblox-*` skills for what it touches (`roblox-building` for maps) | the game's `game.json` | `npm run verify -- games/<game>` green, plus a screenshot if anything visible changed |
| Change the kit (`kit/`) | the `roblox-*` skills for that module, `roblox-luau` | the module's header, its spec in `kit/tests/` | spec added or updated; `npm run verify` green (every game) |
| UI, HUD, menus | `roblox-ui`, `roblox-input` | Conventions below | `npm run verify` (the device layer included); screenshots looked at |
| Saves, data (any change to a data template too) | `roblox-data`, `roblox-deep-dives` | `KitServer.Data`'s header | the template is `Config.data` (its one home; `game.json`'s `contract` only points at it); `npm run verify`, plus the real-DataStore check (Testing below) |
| Effects, particles, trails, glow | `vfx-review`, `roblox-animation-vfx` | `docs/lessons.md` (Effects) | the `vfx-review` loop passed; screenshot shown. A plain guide arrow or beam that only points the way is UI: a screenshot review is enough |
| Generated models | `roblox-building`, `roblox-studio-mcp` | `kit/models.json` (reuse before generating), Studio section below | Michele said yes to the batch; triangles budgeted; `npm run verify` |
| Performance | `roblox-performance` | Studio section below (Performance) | the scene and triangle checks before and after, with numbers |
| Launch, measure, promote, update a live game | `roblox-launch`, `roblox-growth`, `roblox-analytics` | the skill's weekly review | `npm run launch -- games/<game>` passes; `npm run stats` read and the fix chosen by the skill's order; nothing promoted while D1 is under the median |
| Study another game or a genre | `game-study`, `game-research` | `research/tower-of-hell/study.md` (example) | a dated `research/<game>/study.md` with ideas for us and sources |
| Bug or failing test | `roblox-debugging`, plus the skills for that area | the failing output | the cause named, a check that would have caught it, `npm run verify` green |
| Node tools (`tools/`) | none needed | the tool's header | `npm run test:tools` green; a test for new behaviour |

Building one system as one of several agents? Your brief is `docs/system-agent.md`, which overrides "Done when" above: you write and statically check, and the lead runs the rest. Building a game alone, you're both: follow the brief for each system in turn, then do the lead's steps in "Making a game".

Where a skill and this file disagree, this file wins. For example, some skills say an agent can create developer products or passes with `open_cloud_invoke`; here, only Michele creates them.

Skill checklists cover new designs. When changing something that already exists, change only what Michele asked for, and put any other item a checklist flags (say, a store with no item under R$50) in your report as a suggestion.

## Testing

Five layers, cheapest first. **`npm run verify [-- games/<game>]` runs all of them in order** (static check, tool tests, kit specs, then for each game: build, playtest, devices with every `tests/ui/` menu opener) and ends with a PASS/FAIL table: that table is the definition of done for any kit or game change. While iterating, run single layers; before reporting, run `verify`. A layer you can't run (no Studio open, say) goes in `--skip <layer> --why "<reason>"` so it prints as SKIPPED, and you say so.
- `npm run check`: luau-lsp with Roblox's types over the kit and every game (bad members, types, requires), no Studio. Needs `npm run setup` once.
- `npm run test:tools`: the Node tools' own tests, no Studio.
- `npm test`: inside Studio (Edit): a sync round trip (tools/fixtures/sync, byte for byte) and the kit's specs (`kit/tests/*.spec.luau`: Data's session lock against `MockStore`, Receipts, every Obby piece against the jump physics over 25 seeds and 5 levels, Models, Build, Signal, Net, Economy, Numbers). `npm test -- <name>` runs one spec.
- `npm run playtest -- --tests games/<game>`: every check in the game's `tests/` (servers first, then clients) in a real playtest, plus the console must stay clean.
- `npm run device -- [devices…] [--client <check>]`: the game on Studio's device simulator (default newest iPhone and iPad; e.g. `"Galaxy A16" "iPhone 7" "Xbox One" "Average Windows"`), each checked by `tools/checks/ui.client.luau` (off-screen, spilling out of a panel, overlapping, under the touch controls, text under 11 px) and screenshotted. A `--client` check runs first, e.g. one that opens a menu.

With Studio's API access on (Game Settings → Security), `npm run playtest -- --server tools/checks/datastore.server.luau` runs `Data` against the real DataStoreService (its own test store): save, a second server waiting on the lock and taking it over, the first server's save refused, a third reading the last write.

Tests that only teleport prove the rules, not the feel: drive the character for real at least once. While the tools playtest they set Workspace's `TestRun` attribute: test runs are silent (`Fx.muted()`) and `Data` saves to a store of its own for the run, so every run starts fresh and real progress is never touched; only in Studio, and `build` clears a leftover.

## Studio

Michele keeps the game's place open in Roblox Studio with **Assistant → … → Manage MCP Servers → Enable Studio as MCP server** on. The tools in `tools/` start their own connection to it, so **any agent that can run a shell command can do everything below**; they pick the open Studio whose name has `STUDIO_PLACE` in it (default `bloxkit`), or `STUDIO_ID`. Studio's tools can also be wired into the agent itself ("Setting up an agent" below), which is handy for one-off calls but never required.

- `npm run sync -- games/<game>`: pushes the code into Studio (each mapped folder replaced whole). Files own the code: never edit scripts in Studio or with `multi_edit`, the next sync overwrites them.
- `npm run build -- games/<game> [--shot] [--save "<note>"]`: sync, then the map build (`game.json` `build`) in Edit, so the map is saved with the place and visible in Studio. `--shot` screenshots it from `game.json` `shot`; `--save` saves the place (a version in its history; never publishes).
- `npm run playtest -- [--seconds 8] [--tests games/<game>] [--server <check>] [--client <check>] [--shot] [--keep]`: starts Play, runs the checks, screenshots, stops, prints this run's console and fails on script errors or a `FAIL`. `--keep` leaves it running to drive with `npm run studio -- call character_navigation …`, `user_keyboard_input`, more `luau`.
- `npm run studio -- luau <file> [Edit|Server|Client]`, `npm run studio -- call <tool> '<json>'`, `npm run studio -- list`.

- Models live in one shared library, `kit/models.json`: each generated model's request (prompt, size, triangles) and its mesh and texture asset ids. **Look there before asking for a new model: any game can reuse any model by listing its id** in its `game.json` `models` (`"coin"`); a new one is a request object (`{ "id": "lantern", "prompt": "…", "size": [2, 3, 2], "triangles": 800 }`). `build` restores the game's listed models in a place that lacks them, and `npm run test:tools` fails when a game's code uses a model it doesn't list.
- `npm run models -- games/<game> [--only <id>] [--redo <id>] [--adopt <id>=<tag>]`: makes the game's requested models that aren't in the library yet with Studio's AI generator (`generate_mesh`, or `generate_avatar` for `"kind": "avatar"`), files each in ServerStorage.Models under its id, and adds it to the library. `--redo` remakes one for every game that uses it. `--adopt` files something already generated in Studio (by its generator tag). Map code places them with `KitServer.Models.place(id, cframe, { height | fit | size, … })`, which returns nil for a model not made yet, so keep a part-built fallback for anything gameplay needs. Give anything with many copies a low `triangles` (coin ~300, small props ~800): the default (~5,000) adds up fast. Every generation is a permanent asset on Michele's account: ask before making a new batch.
- Performance: Studio's own built-in skills first (served by Studio's MCP server, not the files in `.claude/skills`: `npm run studio -- call skill '{"skill_name":"rbx-scene-analysis"}'`, also `rbx-perf-profiling`), then `npm run playtest -- --client tools/checks/scene.client.luau` (draw calls, triangles per view, memory, leaks) and `tools/checks/triangles.client.luau` (triangles per model × copies). The motion loop's cost is on `KitClient.Motion`'s `CostMs` attribute.

One place holds one game at a time: building another game into it replaces Workspace.Map and the Game folders (the kit and ServerStorage.Models stay). Build the right game back before saving.

Publishing stays with Michele (File → Publish to Roblox): the MCP server can't publish yet. So does creating Robux developer products (Creator Dashboard); a game turns its Robux options on by putting their ids in Config (`products`), and `KitServer.Receipts` grants them.

## Studying other games

Before pitching or redesigning, study what's working: load the `game-study` skill. `npm run research -- benchmark [--genre <x>]` for what the top games charge, sell, badge and update (into `research/benchmarks/`, the numbers `roblox-game-design` prices against), `npm run research -- charts top-trending --genre <x>` for the leaders, `research game "<name>" --icons` for any game's stats, store, badges and screenshots, `research videos search/grab` for gameplay sheets, stills and transcripts (or a video tool your agent has, such as nametag's `watch_video`, for a quick look), `research wiki` for mechanics, `research repos` for open-source Roblox code. How deep before a pitch: a study of the genre under 30 days old is enough; without one, at least the charts and a `research game` snapshot of the top three (videos and wikis when the pitch depends on how they play). Write findings to `research/<game>/study.md` with ideas for us; build what Michele picks with the kit and our own look, never another game's assets. Example: `research/tower-of-hell/study.md`, whose height meter became `KitClient.RaceMeter`.

## Making a game

1. Asked for a game, load `roblox-game-design` and `game-study`, read its genre's `GENRE.md`, any studies in `research/` for it, the newest `research/benchmarks/` file for its genre (run `npm run research -- benchmark --genre <genre>` if there's none from the last 30 days), and the other games' `game.json` pitches. Pitch first and wait: for each idea, the name, the hook in one line, the core loop (moment, session, long term), the first 30 seconds and first 5 minutes, what's on screen, the store ladder with prices against the benchmark, why a player comes back tomorrow, and how a session goes; then the skill's pitch checklist with every item answered. Without a given idea, pitch 3; with one, pitch that idea (with a variant or two if it helps). If no folder in `docs/genres/` fits, say which is closest and write `docs/genres/<genre>/GENRE.md` once the pitch is picked; `research benchmark --genre <text>` matches Roblox's own genre labels (e.g. "party", "obby", "simulation"), so use the word Roblox uses. Start only once Michele picks one and says go.
   Which place: ask Michele whether the game gets a place of its own (then set `place`). Until it does, build into the shared place, and build the game it held back before saving (One place holds one game, above).
2. `npm run new -- <game> --blank` starts a game from `tools/templates/blank` (a ground, a spawn, the kit wired up, one check); `--from <game>` copies an existing game instead. Write `game.json`: pitch, loop, `systems` (each one's files, the kit it uses, a brief); the data template goes in Config (`data`); set `place` once Michele has made the place.
3. Build the systems in parallel when there's more than one and your agent can start others (Claude Code's subagents, Codex or Cursor background agents, a second session): **one agent per system, all started at once**, each with the prompt at the top of `docs/system-agent.md`. An agent that can't start others builds the systems one after another, each to the same brief. Agents write only their own files and their `tests/` checks; they don't sync or playtest (one Studio, one playtest at a time). Meanwhile, write whatever is shared (Config, remotes' names, data template) yourself first, since every system reads it.
4. `npm run check`, then `npm run build -- games/<game> --shot`, look at the screenshot, then `npm run playtest -- --tests games/<game>` until it's clean, and `npm run device` for phones and tablets. Send a system's failures back to the agent that built it, if your agent can message it, rather than fixing them all yourself.
5. Drive it like a player at least once (`--keep`, `character_navigation` to the first goal, a screenshot), since checks that teleport can't tell whether a jump is possible.
6. `npm run build -- games/<game> --save "<what changed>"`, tell Michele it's ready to try (Studio's Play button) and what to look at.
7. Move anything reusable a game wrote inline into `kit/`, and add what went wrong to `docs/lessons.md`.

## Launching and running a game

A game isn't done when it's built: it's released small, measured, fixed and updated, in a loop. Load `roblox-launch` and follow it:
1. `npm run launch -- games/<game>` until it passes, plus its by-hand list. Michele publishes.
2. A soft launch: a week of data before any promotion.
3. `npm run stats -- games/<game>` (and `--funnel`), then fix the first problem in the skill's order.
4. Promotion once day-1 retention holds: `npm run thumbnails` for store images.
5. Weekly updates, and the skill's weekly review every week.

Analytics needs Michele's API key in `.env`, which is never committed or shown.

## Skills

Read the `SKILL.md` of every one that matches the task ("Start here" says which); each says at the top when it applies.

| Skill | Use it for |
| --- | --- |
| `roblox-game-design` | Fun, the first minutes, retention, progression, store and Robux prices, live ops: every rule cited, with checklists. Pitches and any player-facing design. |
| `game-study` | Studying live games or a genre with `npm run research` before designing: UI, loop, store, updates. |
| `game-research` | A deeper dated study of one game: videos with transcripts, its page, wiki crawl, analysis checklists. |
| `roblox-simulator-economy` | Simulator, tycoon and idle economies: upgrade curves, income, rebirth pacing, big numbers, egg odds (with a Lune calculator). |
| `roblox-monetization` | Passes, developer products, receipts, subscriptions, free trials, paid random items, purchase policy. |
| `roblox-analytics` | AnalyticsService: economy, funnel and custom events, Journeys, limits. |
| `roblox-launch` | Launching and growing a live game: `npm run launch`, `npm run stats` (analytics against benchmarks, the funnel), `npm run thumbnails`, what to fix first, promotion, live ops, the weekly review. |
| `roblox-growth` | Home recommendations, dashboard stats, Kids & Select, experiments, ads, thumbnails, LiveOps. |
| `roblox-ui` | HUDs, menus, shops, safe areas, scaling, gamepad focus, phone, tablet, console. |
| `roblox-input` | Touch, gamepad, keyboard and mouse, action buttons, key binds. |
| `roblox-camera` | Occlusion, screen raycasts, shift lock, zoom, shake, cutscenes, spectating. |
| `roblox-building` | Maps, geometry, props, generated assets, lighting, atmosphere, post effects. |
| `roblox-animation-vfx` | Animator and animation playback, particles, trails, Highlight. |
| `vfx-review` | Any particle effect, aura, trail, beam or glow: a blind side-by-side review loop before it ships. |
| `roblox-audio` | Sounds and music: AudioPlayer graphs, legacy Sound, uploads, spatial mix. |
| `roblox-data` | DataStores, saves, leaderboards, MemoryStore, MessagingService, quotas. |
| `roblox-networking` | Remotes, replication, argument validation, hit checks, rate limits. |
| `roblox-security` | Exploits: duplication, economy, purchases, admin, leaks, bans. |
| `roblox-architecture` | Where code runs and loads: RunContext, containers, startup order, require, Actors, teleports. |
| `roblox-luau` | Luau itself: tasks, coroutines, connections and leaks, metatables, buffers, types. |
| `roblox-physics` | Ragdolls, knockback, network ownership, raycasts, debris. |
| `roblox-npc-ai` | NPCs and enemies: pathfinding, Humanoid movement, many-NPC cost. |
| `roblox-text` | Chat, text filtering, player-written text, translation. |
| `roblox-performance` | Lag, low FPS, memory, phone crashes, load time, streaming. |
| `roblox-debugging` | Finding and fixing bugs and failing tests, Studio vs live gaps. |
| `roblox-studio-mcp` | Working in Studio through its MCP server: scripts, playtests, captures, input, AI generation, Open Cloud. |
| `roblox-tooling` | Rojo, asset uploads, Wally, Rokit, Selene, StyLua, Lune, luau-lsp, CI. |
| `roblox-cloud` | Open Cloud from outside Studio: API keys, OAuth, webhooks, secrets, publishing. |
| `roblox-publish-checklist` | Before publishing or updating a live game. |
| `roblox-deep-dives` | Long references when a skill isn't enough: session locking, responsive UI, multi-client tests, remote validation. |

`npm run test:tools` fails if a skill folder is missing from this table.

## Setting up an agent

Any agent that reads files and runs shell commands works here; it should read this file first (most do by themselves: `AGENTS.md` is read by Codex, Cursor, Copilot, Jules and others, and `CLAUDE.md`, which imports it, by Claude Code; Gemini CLI reads it once its settings list it as a context file: `"context": { "fileName": ["AGENTS.md"] }` in `~/.gemini/settings.json`).

1. `npm run setup` once (Node 22+): the static-check tools.
2. Studio open on the place with **Enable Studio as MCP server** on (README).
3. Optional, Studio's own tools inside the agent: Studio's **Quick connect** (Manage MCP Servers) sets it up for the agents it lists, or add a stdio server running `/Applications/RobloxStudio.app/Contents/MacOS/StudioMCP` to your agent's own MCP settings (Claude Code gets it from `.mcp.json` here; Codex from `[mcp_servers.Roblox_Studio]` in `~/.codex/config.toml`; Cursor, VS Code and Gemini CLI from their user settings).
4. Things some agents have and others don't, and what to do without them:
   - starting other agents: build parallel systems one after another instead, and for `vfx-review`'s blind reviewer (or the dry run in `docs/lessons.md`) ask Michele to open a fresh session with the reviewer's brief;
   - showing images to Michele: save screenshots (the tools print their paths) and point to them;
   - looking at images yourself ("look at the screenshot"): rely on the checks that measure the screen (`tools/checks/ui.client.luau` via `npm run device`, `scene` and `triangles`), and ask Michele to look at the screenshots before calling anything visual done;
   - a skill loader: read the `SKILL.md` files.

## Conventions

- Maps are code (`Map.build()` in the game's server folder) built in Edit and saved with the place; the server only builds when `Workspace.Map` is missing. Parts get behaviour from tags and attributes (`Kit.Tags`), not scripts inside parts.
- The server owns the truth: the client asks through remotes (made by the server at startup with `Net`) and the server checks every price, cooldown and stage. State the HUD needs goes on Player attributes.
- Player data changes only through `Data.update`. `Data` keeps working without DataStores (Studio without API access) and says so once; with them, its session lock keeps two servers from overwriting a player (a server that loses the lock stops saving and kicks them to rejoin).
- Money: coins are spent and upgrades priced through `KitServer.Economy`; Robux developer products through `KitServer.Receipts` only (never grant from a client remote); game-pass perks from the server's ownership check, not saved data. Ids go in the game's Config: `products = { name = id }`, `passes = { name = id }`, 0 until Michele makes them (a 0 hides that offer). Prices are read live with `GetProductInfoAsync`; the price you recommend, with its benchmark row, goes in the report and in a comment by the id.
- UI is laid out in pixels for 1100×620 and `Ui.screen` scales it to the device; keep text 20 px or more so it stays readable on phones. On touch screens keep buttons out of the bottom corners (thumbstick, jump). Menus are `Ui.modal` (it hides the touch controls while open).
- Things a player rides or dodges move on the client (`KitClient.Motion`, in step with the server clock), with their velocity set so they carry riders.
- Every stage or level must be beatable at default movement: WalkSpeed 16 and JumpHeight 7.2 clear about 8.5 studs flat; keep gaps ≤ 6.5.
- Luau: tabs, a header comment on every module saying what it's for and how to use it, `PascalCase` modules, `camelCase` functions, services fetched at the top.
- Text: emoji in UI only from the set known to render (🏆 💰 📍 🛒 ⏭ 🌈 👟 🦘 🎵 ⛏️ 🎒); 🪙, ↺ and ✕ show as blanks.

## Gotchas

- `list_roblox_studios` can come back empty for the first second of a new connection; `tools/studio.mjs` retries.
- `get_console_output` is the whole log, and Studio clears it when Play starts; `playtest.mjs` prints a marker to find its own lines.
- `screen_capture` needs a `capture_id`. Edit-datamodel tools fail while a playtest runs.
- `screen_capture` (so `--shot` and `npm run device` screenshots) leaves out BillboardGuis with `AlwaysOnTop` on, though players see them: `KitClient.Guide`'s marker is one. Check those with a probe (its `AbsoluteSize`, `WorldToViewportPoint`) or ask Michele to look in Play.
- `execute_luau` freezes Studio until it yields: long builds `task.wait()` between chunks (Map.build does per stage).
- Edit mode caches `require`; sync recreates every script, so a build right after a sync gets the new code.
- If your agent runs commands in a sandbox that can't write everywhere (Claude Code's can't write outside its working folder), the tools still reach Studio, but set `CAPTURES_DIR` to a folder it can write for screenshots.
- DataStores need **Game Settings → Security → Enable Studio Access to API Services** in Studio; until then progress lasts one session.
- On a part's top face, SurfaceGui text runs along its LookVector; `Build.label` turns it 90° so it reads upright walking forward.
