// The model library: every generated model any game uses, in models/library.json, keyed by id. Each entry is the
// request that made it ({ prompt, size, triangles, kind, name }) plus what Studio's generator returned: its parts'
// mesh and texture asset ids, sizes and layout. A game lists the ids it uses in game.json "models", either a
// library id ("coin") or a request for a new one ({ "id": "lantern", "prompt": "…", "size": [2, 3, 2] }), which
// `npm run models` makes and adds here. `npm run build` restores the game's models from here, so any game can
// reuse any model without generating it again. Avatars ("kind": "avatar") are recorded too, but a rig can't be
// rebuilt from mesh ids: in a place that lacks one, `npm run models -- games/<game> --redo <id>` makes it again (a new permanent asset:
// ask Michele first).
import { existsSync, readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { ROOT } from "./studio.mjs";

export const LIBRARY = join(ROOT, "models", "library.json");

export function readLibrary() {
  return existsSync(LIBRARY) ? JSON.parse(readFileSync(LIBRARY, "utf8")) : {};
}

export function writeLibrary(library) {
  const sorted = Object.fromEntries(Object.keys(library).sort().map((id) => [id, library[id]]));
  writeFileSync(LIBRARY, JSON.stringify(sorted, null, 2) + "\n");
}

// A game's models as requests: each string id is looked up in the library; objects are new requests. Throws on an
// id that's neither, or two entries with one id.
export function gameModels(game, library = readLibrary()) {
  const seen = new Set();
  return (game.models ?? []).map((entry) => {
    const request = typeof entry === "string" ? library[entry] && { id: entry, ...library[entry].request } : entry;
    if (!request?.prompt) throw new Error(`model "${entry.id ?? entry}" isn't in models/library.json and has no prompt`);
    if (seen.has(request.id)) throw new Error(`model "${request.id}" is listed twice`);
    seen.add(request.id);
    return request;
  });
}
