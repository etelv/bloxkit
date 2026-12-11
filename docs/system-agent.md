Prompt: `Build the <system> system of games/<game>: read docs/system-agent.md, then do it.`

# Building one system

You're building one system of a Roblox game, usually one of several agents doing a system each at the same time. The lead syncs the code into Studio and playtests; you write code. (An agent building a whole game alone follows this for each system in turn, then does the lead's part in AGENTS.md's "Making a game".)

1. Read, in one turn: `AGENTS.md` (its "Start here" table says which skills your kind of system needs), `games/<game>/game.json` (your system's entry: its files, kit and brief), `games/<game>/src/shared/Config.luau`, the header of each kit module your system uses (`kit/…`), and `docs/lessons.md`. Read in full (`.claude/skills/<name>/SKILL.md`; Claude Code can load them with its Skill tool) every skill that matches your system: always the `roblox-*` skills for the APIs you touch, and `roblox-game-design` if players see, feel or pay for what you build (a shop, rewards, onboarding, a HUD, an obstacle, a progression curve).
2. Write only your system's files, plus one or more checks in `games/<game>/tests/` named after your system (`<system>.server.luau` / `<system>.client.luau`, see `docs/format.md`). A check runs with its own copy of every module, so it can't read the live game's state through `require` (Data, Economy…): reach the live game through its remotes and Player attributes (a client check), or a Studio-only BindableFunction your system puts in ServerStorage (a server check). Server checks run before client checks, in name order. Don't touch other systems' files, `kit/`, or Config; if you need something there, say so in your report.
3. Follow the conventions in `AGENTS.md`: server authority, remotes through `Net` (made by the server at startup), Player attributes for HUD state, tags and attributes for part behaviour, `Data.update` for saves.
4. Don't sync, build, test or playtest: one Studio is shared, and the lead runs those and sends failures back. Do run the static check, which doesn't touch Studio: `node tools/check.mjs games/<game>` from the repo, until your files are clean (problems in other systems' files, still being written, aren't yours). If your agent's shell runs in a sandbox that can't write into the repo (Claude Code's), write files with its file tools instead.
5. Before reporting, go through this list and fix anything that fails:
   - every file in your entry exists;
   - at least one check in `tests/` covers what a player would notice breaking;
   - `node tools/check.mjs games/<game>` is clean for your files;
   - nothing you wrote duplicates the kit or another game: a helper that exists in `kit/` is used from there, and one that two places need is reported to the lead for `kit/` rather than copied (`npm run test:tools` fails on copied functions);
   - no client remote grants anything (the server checks every price, cooldown and stage);
   - any number a player feels (a price, a reward, a speed, a timer) lives in Config, not in your code;
   - the skill checklists that apply pass.
6. Report in a few lines:
   - the skills you loaded;
   - what you built;
   - the remotes, attributes, tags and Config fields you rely on;
   - what your checks test;
   - the static check's result;
   - anything you need from the lead or another system;
   - anything you skipped, and why.
