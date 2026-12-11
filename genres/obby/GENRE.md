# Obby

An obstacle course: get from the start to the top (or the end) through stages of jumps and hazards, with a checkpoint at the start of each stage. The pleasure is "one more try": short stages, instant respawn on the last checkpoint, and visible progress (stage number, a bar, the tower above you). Reference games: Tower of Hell, Mega Easy Obby, Escape Running Head.

## Loop
1. Spawn in the lobby, see the course rising ahead.
2. Clear a stage (10–30 s), touch the next pad: saved, a toast, a burst.
3. Die, respawn on the pad within 1.5 s, try again.
4. Coins on the way buy cosmetics (trails), comfort (speed, jump) or a skip.
5. The finish: a win, confetti, back to the start with the win counted.

## Building one (kit)
- `KitServer.Obby` pieces: `jumps`, `steps` (riser), `stripes`, `movers`, `spinner`, `vanish`, `truss` (riser), `bounce` (riser), `conveyor`, `beams`. Each takes `ctx` (parent, coins folder, rng, level 0–1, zone colours) and the CFrame where it starts, and returns where the path goes on. Difficulty comes from `level`.
- A stage = a checkpoint pad + one riser + one obstacle, so the course climbs and never folds onto itself. Zones (in Config) pick the obstacle pool, colours, material and lighting.
- Tags do the rest: `Kill`, `Vanish` (server), `Mover`, `Spinner`, `Bounce`, `Conveyor` (client), `Checkpoint`, `Coin`, `Finish` (the game's server).
- Every gap within the jump budget at default movement (≤ 6.5 studs flat); upgrades make it easier, never possible.

## Feel
- Bright zone colours, neon only for danger (red) and bounce (green), gold for coins and the finish.
- Lighting per zone (time of day, haze) changes the mood as you climb.
- Feedback for every success: toast, burst, a sound, the bar filling.

## Money (when publishing)
- Skip-stage as a developer product (Robux), next to the coin skip.
- Game passes: speed, gravity coil, a VIP trail. Never sell what makes a stage possible.

## Next pieces to add to the kit
Rising lava stage, wall hops, wind fans, swinging axes, a timed door, ice (low friction), invisible-until-close platforms.
