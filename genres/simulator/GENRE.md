# Simulator

Click (or swing, or walk) to collect something, sell it for currency, buy upgrades that collect faster, unlock new areas with bigger numbers, rebirth for a multiplier. Pets that follow you and multiply income are the usual long-term goal. Reference games: Pet Simulator 99, Bee Swarm Simulator, Strongman Simulator.

Reference game: **Blox Miner** (`games/miner`): mine ores by clicking, fill a backpack, sell at a pad, upgrade the pickaxe and backpack, unlock gated zones. Read `.claude/skills/roblox-simulator-economy` (cost curves, rebirths, offline income, exploit-proof server economy) before designing one.

## Kit
- `KitServer.Economy`: upgrade curves (`base + step·(n−1)`, cost `cost·growth^(n−1)`, a max), `buyUpgrade`, `earn`, `spend`, every argument validated on the server.
- `Kit.Numbers.format`: 1.2K, 3.4M… cut, never rounded up, so a balance never looks bigger than it is.
- `Ui.modal` for upgrade panels; `KitServer.Receipts` for Robux boosts.

## Patterns from Blox Miner
- Gates are per player: a wall that every client opens for itself once its zone is in the player's `Zones` attribute, with the server refusing hits in locked zones (and an invisible barrier above low walls, so the gate is the only way in).
- A full backpack refuses the hit rather than wasting the ore.
- Ore health is one server table for everyone; a broken ore hides and grows back on a timer.

## Kit to add next
- Rebirths and multipliers on top of Economy.
- Pets: follow, equip slots, eggs with weighted odds shown to the player (and disclosed, as Roblox requires for paid random items).
