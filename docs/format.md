# game.json

One per game, in `games/<game>/game.json`. It's the brief everyone works from: the lead writes it, system agents read it, the tools read `build` and `shot`.

```jsonc
{
  "name": "Blox Tower",                // shown to players
  "test": true,                        // a test game for the kit and tools, never released (leave out for a real one)
  "genre": "obby",                     // a folder in docs/genres/
  "pitch": "…",                        // two or three sentences: the hook and what you do
  "place": { "placeId": 0, "universeId": 0 },   // the Studio place it's built into
  "build": "ServerScriptService.Game.Map",       // a ModuleScript with build(): run in Edit by npm run build
  "shot": { "camera": [x, y, z], "lookAt": [x, y, z] },   // where build --shot looks from
  "loop": ["…", "…"],                  // the core loop, one step per line
  "systems": [                         // the pieces agents build in parallel
    {
      "id": "hud",
      "files": ["src/client/Hud.luau"],          // the only files this system's agent writes
      "kit": ["KitClient.Ui", "KitClient.Fx"],   // kit modules it builds on
      "brief": "…"                                // what it does, what it talks to (remotes, attributes)
    }
  ],
  "models": [                          // generated models it uses (tools/library.mjs)
    "coin",                                       // one already in kit/models.json, by id
    { "id": "lantern", "prompt": "…", "size": [2, 3, 2], "triangles": 800 }   // a new one: npm run models makes it
  ]
}
```

What Data saves per player is not in game.json: it's `dataStore` and `data` (the template) in the game's
`src/shared/Config.luau`, the one place the server, the HUD and the checks read it from.

## Systems

Split a game into 3 to 6 systems of about the same weight, each owning its files: the map, progress (the server rules), the HUD, a shop, NPCs… A system's brief names everything it shares with others: remote names and their arguments, Player attributes, tags and attributes on parts, Config fields. Write those shared things (Config, the data template, remote names) before the agents start, so systems built at the same time agree.

## Tests

`tests/*.server.luau` and `tests/*.client.luau` are Luau chunks run during a playtest (`--server` / `--client`). Each returns one line: `PASS what it checked` or `FAIL what went wrong`. Server checks can move the player's character (`PivotTo`) to trigger touches; client checks can fire remotes as the player. Give each system at least one.
