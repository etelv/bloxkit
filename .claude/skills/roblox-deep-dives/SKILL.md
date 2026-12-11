---
name: roblox-deep-dives
description: "Longer Roblox references for when a roblox-* skill isn't enough: session locking, responsive UI, multi-client testing, remote validation, ownership."
when_to_use: "Saving that must survive two servers (session locks, versions, budgets, RTBF), UI that must fit phones/tablets/console, testing with several clients or a bad network, validating remotes, physics queries and network ownership, character lifecycle."
---

# Roblox deep dives

Reference docs from [awesome-gamedev-agent-skills](https://github.com/gamedev-skills/awesome-gamedev-agent-skills) (Apache-2.0), kept whole. Load the matching `roblox-*` skill first (it's shorter and newer); open one of these when you need the long version. Each file is named `<their skill>--<topic>.md`.

| File | Read it when |
|---|---|
| `references/datastores--sessions-and-limits.md` | Session locking (so two servers never overwrite each other), versions and metadata, ordered-store paging, request budgets, RTBF deletion, Open Cloud access. `KitServer.Data` has no session lock yet: read this before a game where duplication matters (trading, rare items). |
| `references/ui--responsive-layout.md` | Laying out UI that fits phone, tablet, PC and TV: structure before coordinates, flex layouts, safe areas, density, the device matrix to check. |
| `references/ui--input-navigation.md` | Gamepad and keyboard navigation of menus, selection, focus. |
| `references/studio-workflow--studio-verification.md` | Choosing the test mode (Run, Play, Server & Clients, Device and Network Simulator), `TestService` / `StudioTestService` multiplayer tests, and how to report what was actually verified. |
| `references/studio-workflow--studio-mcp.md` | Another take on driving Studio over MCP. |
| `references/networking--validation-and-testing.md` | A contract worksheet for each remote, the order to validate arguments in, replication choices, the Server & Clients test matrix. |
| `references/luau--client-server.md` | What runs where, and what a client can and can't be trusted with. |
| `references/physics--queries-and-ownership.md` | Raycasts, overlap queries, network ownership of moving assemblies. |
| `references/characters--lifecycle-and-animation.md` | Spawning, respawning, character loading order, animation. |
