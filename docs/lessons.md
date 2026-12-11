# Lessons

Short rules, each with a one-line why. Read before a task; after a mistake or a fix, add one under its topic.
Some came from [claude-roblox-gamedev-kit](https://github.com/0CE4NS/claude-roblox-gamedev-kit)'s list (MIT), from a real Roblox project.

## Showing work
- **Look at every screenshot before showing it, and reproduce the player's view (angle, distance) before calling a visual fix done.** *Why:* fixes checked from another angle still showed the problem from the player's.
- **Before saying something is gone, search the whole place (ServerStorage too).** *Why:* models reported removed had only been swapped.
- **Teleporting checks prove the rules, not the course:** drive the character for real at least once (`character_navigation`, input) before calling a level playable.

## Feedback and taste
- **Change only what Michele named; list every change.** *Why:* unasked tweaks made liked things worse.
- **When a look is approved, freeze it.** *Why:* every tweak after a liked preview made it worse.

## Roblox Studio
- **Particles only simulate inside the real camera view:** point the client camera at them, wait 2–4 s, then capture.
- **Screenshots can leave the Edit camera Scriptable:** reset it as the last Studio action.
- **`ModuleScript.Source` set from code fails at 200,000 characters or more:** split big data into several modules.
- **Check Toolbox models for hidden scripts before using them.** *Why:* fake popups and obfuscated loaders hide in free models.
- **Emoji: 🪙, ↺ and ✕ render as blanks in Roblox text** (found 2026-12-09); use 💰, 📍 and a plain X.
- **Top-face SurfaceGui text runs along the part's LookVector.** *Why:* the START sign read sideways until it was turned 90°.

- **Big hazard surfaces: a deep colour on plain Plastic under a faint Neon skin (Transparency ~0.82), not all-Neon or a dark texture.** *Why:* CrackedLava read as grey water from up the tower; a Neon sea flooded every view with glow (Michele: too much); plain matte had too little (Michele: turned down too much). Plastic (232, 82, 14) + skin (255, 120, 30) glows and still takes shadows. Bloom: Intensity 0.6, Size 18, Threshold 1.8.

## Generated models
- **Generate a handful at a time.** *Why:* 15 at once got "Rate limit exceeded" and two "Unable to generate Model"; one by one, the retries all worked.
- **Look at a lineup before using them** (clone each into a row, one screenshot). *Why:* gold things came out pale beige; `generate_texture` fixed them.
- **`generate_texture` only resolves Workspace paths, and its upload sometimes fails:** retexture a copy in Workspace, retry once, then `--adopt` the result.
- **Avatar generation can fail at upload ("Unknown Error") after minutes:** keep a fallback; retry later.
- **`generate_animation` needs the rig in Workspace and returns a published animation id;** anchor only the rig's root (`Models.place` does), or the clip can't move its limbs.
- **Check generated meshes for extras the prompt didn't ask for.** *Why:* "cartoon cloud" came with lightning bolts under it; say what must not be there ("nothing underneath, no lightning").
- **A regenerated model can come in a different pose:** the low-poly coin came lying flat (thinnest along Y); `Obby.coin` stands flat templates up, and Motion spins about the world's up axis.
- **Gold textures come out pale tan from a distance, even re-textured:** for small shiny pickups, clear the TextureID and colour the mesh (Foil, gold); the shape carries the detail.
- **Cutting triangles on repeated props pays:** coin 1,450 → 300, flower bush and flag ~5,000/3,300 → 800 took the overview from 637k to 406k triangles and the lobby from 300k to 200k (2026-12-10).
- **Prompt style that worked:** "<object>, stylized chunky cartoon Roblox game style, bright saturated colours, clean shapes", with a bounding size close to the real one.

## Effects
- **Self-reviews pass bad effects:** use a blind fresh reviewer against a goal board (`vfx-review` skill). *Why:* an effect went through eight rejected rounds while self-reviews kept approving.
- **Check moving effects by their motion:** 6–10 consecutive frames ~0.1 s apart, or a `screen_capture` video in Play.
- **A Beam lays an image's width across the ribbon and its height along it.** Test a new beam texture on a flat strip first.
- **Judge effects by day:** additive white washes out against the sky.

## Saving
- **With Studio's API access on, every playtest writes the real store:** test runs read the last run's progress (already-owned items, later stages) and fill real players' records. Test runs save to a store of their own (`TestRun` → `<store>_test_<token>`).
- **The test store's name must come from the run, not the server:** keyed by each Data copy's job id, two "servers" in one check wrote to different stores and B never saw A's save.
- **The real-store check passes:** a second server waits ~3 s on a live lock, then takes it over; the first server's next save is refused (`tools/checks/datastore.server.luau`, 2026-12-10).

## Performance
- **Measure before and after, in the same spot:** the motion loop went 1.45 → 0.33–0.7 ms/frame with BulkMoveTo, a 120-stud ambient radius and `--!native`; the radius and native did most of it (BulkMoveTo alone barely beats per-part CFrame at ~70 parts). Ignore Studio's frame time while unfocused (~66.7 ms, throttled).
- **Studio's own built-in skills (served by its MCP server, not `.claude/skills`) come first for performance:** `list_skills`, then `rbx-scene-analysis` (`tools/checks/scene.client.luau`) and `rbx-perf-profiling`. *Why:* roblox-performance points to them and I skipped them; the scene check found the real lever (triangles) in one run.
- **Small repeated props need a low `triangles` in game.json:** the generator's default (~5,000) gave a 2-stud flower bush 4,998 and each coin 1,450; four repeated props were two thirds of the scene's triangles. Aim for coin ~300, small props ~800, big single props can keep the default. `tools/checks/triangles.client.luau` lists the cost per model.
- **`CollisionFidelity` set on a part outside the DataModel doesn't stick:** tune meshes after parenting the map (`Models.tuneAll`). Check settings by reading them back: a `pcall` that "works" can do nothing.
- **`Workspace.PlayerCharacterDestroyBehavior` doesn't exist in this Studio (2026-12)** although roblox-performance recommends it: destroy a leaving player's character yourself.

## Mobile and UI
- **Run `npm run device` on a small Android and an old iPhone, not just the newest iPhone.** *Why:* the 685×338 Galaxy A16 was the only one that caught text at 8–9 px and the stage card overlapping the shop.
- **`AbsolutePosition` counts from below the top bar for every ScreenGui, even one with IgnoreGuiInset** (that one starts at −inset). Screen position = AbsolutePosition + GuiInset.
- **A UIScale on a ScreenGui shrinks a full-screen child too:** a dimming backdrop needs its own unscaled ScreenGui (`Ui.modal` does it).
- **A dimmer can't sit between the HUD and a panel inside the HUD:** give the panel its own ScreenGui above the backdrop.
- **Menus on touch screens hide the touch controls while open** (`GuiService.TouchControlsEnabled`), or their buttons end up under the thumbstick on small phones.
- **A check script gets its own copy of the game's modules** (execute_luau has its own require cache): set state through instances and attributes, not the game's module functions.
- **Each check should be shown to fail once:** break the thing on purpose (a wider jump gap, a skipped lock check) and see it caught. *Why:* the UI check missed text spilling out of its card until it was taught to, and a first all-PASS run proves little.

## Building with agents
- **Write the contract before starting agents** (Config, data template, remote names and arguments, Player attributes, tags): three agents built Blox Miner in parallel and their systems fit first time. The one ambiguity ("Mined: ore id": the part or the type?) cost a fallback in the client.
- **Agents' checks are where their bugs hide:** one read the live game through its own module copy (sees nobody), one re-mined the ore whose regrowth it was timing. Run every check, and read a failure as "check or game?" before fixing.
- **A check that throws must still stop the playtest:** the tools now count a thrown check as FAIL and carry on.
- **After changing the guidance (AGENTS.md, a skill, this brief), dry-run it, once as a Claude Code agent and once as a generic one (no skill loader, no helper agents):** give a fresh agent a realistic request with no hints ("add a VIP pass to Blox Miner and make the first minute better"), plan only, and ask what was unclear or skippable. The first run found requests spanning several rows, no game-pass path in the kit, skills contradicting the guide on creating products, and no rule for which benchmark to quote; all fixed.
- **Real input at least once:** aim with the player's own follow camera (`WorldToViewportPoint` after it settles) and `user_mouse_input` at that point; a Scriptable camera set from a check is overridden.

## Gameplay
- **Riders stay on client-moved platforms only if the platform's velocity is set each frame** (`AssemblyLinearVelocity`); measured 0.0 drift over 20 studs with it.
- **A part that only moves on the client is only touched there:** kill it on the client too (the spinner sweepers).
