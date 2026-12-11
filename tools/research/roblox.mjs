// Roblox's public web APIs, read-only and without a login: what anyone can see on a game's page, its store, its
// badges and the discover charts. Used by tools/research.mjs. Polite by default: one request at a time with a
// short gap, and retries (with backoff) on 429 and 5xx, since the limits are per IP and undocumented.

const GAP_MS = 250;
let last = 0;
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

export async function get(url, { tries = 5 } = {}) {
  for (let attempt = 1; ; attempt++) {
    const wait = last + GAP_MS - Date.now();
    if (wait > 0) await sleep(wait);
    last = Date.now();
    let res;
    try {
      res = await fetch(url, { headers: { accept: "application/json", "user-agent": "bloxkit-research/1.0" } });
    } catch (e) {
      if (attempt >= tries) throw new Error(`${url}: ${e.cause?.code ?? e.message}`);
      await sleep(1000 * attempt);
      continue;
    }
    if (res.status === 429 || res.status >= 500) {
      if (attempt >= tries) throw new Error(`${url}: HTTP ${res.status}`);
      await sleep(Number(res.headers.get("retry-after") ?? 0) * 1000 || 1500 * attempt);
      continue;
    }
    const text = await res.text();
    let body;
    try {
      body = JSON.parse(text);
    } catch {
      body = text;
    }
    if (!res.ok) throw new Error(`${url}: HTTP ${res.status} ${typeof body === "string" ? body.slice(0, 200) : JSON.stringify(body).slice(0, 200)}`);
    return body;
  }
}

// Every item of a cursor-paged list. `pick(body)` returns { items, next }.
async function pages(makeUrl, pick, max = 500) {
  const out = [];
  let cursor = "";
  while (out.length < max) {
    const { items, next } = pick(await get(makeUrl(cursor)));
    out.push(...items);
    if (!next) break;
    cursor = next;
  }
  return out;
}

// A place id, a universe id, a game URL or a name → the universe id. Names go through Roblox's search.
export async function resolve(query) {
  const s = String(query).trim();
  const url = s.match(/roblox\.com\/games\/(\d+)/);
  if (url) return placeToUniverse(url[1]);
  if (/^\d+$/.test(s)) {
    // A number could be either: try it as a place first (most links and ids people have are places).
    try {
      return await placeToUniverse(s);
    } catch {
      return Number(s);
    }
  }
  const results = await search(s, 1);
  if (!results.length) throw new Error(`no game found for "${s}"`);
  return results[0].universeId;
}

export async function placeToUniverse(placeId) {
  const body = await get(`https://apis.roblox.com/universes/v1/places/${placeId}/universe`);
  if (!body.universeId) throw new Error(`place ${placeId} has no universe`);
  return body.universeId;
}

export async function search(query, limit = 10) {
  const body = await get(
    `https://apis.roblox.com/search-api/omni-search?searchQuery=${encodeURIComponent(query)}&sessionId=bloxkit&pageType=all`,
  );
  const games = [];
  for (const group of body.searchResults ?? []) {
    if (group.contentGroupType !== "Game") continue;
    for (const g of group.contents ?? []) games.push({ universeId: g.universeId, placeId: g.rootPlaceId, name: g.name, playing: g.playerCount });
  }
  return games.slice(0, limit);
}

// Details for up to 50 universes at once.
export async function games(universeIds) {
  const out = [];
  for (let i = 0; i < universeIds.length; i += 50) {
    const ids = universeIds.slice(i, i + 50).join(",");
    const [details, votes] = await Promise.all([
      get(`https://games.roblox.com/v1/games?universeIds=${ids}`),
      get(`https://games.roblox.com/v1/games/votes?universeIds=${ids}`),
    ]);
    const byId = Object.fromEntries((votes.data ?? []).map((v) => [v.id, v]));
    for (const g of details.data ?? []) {
      const v = byId[g.id] ?? {};
      const total = (v.upVotes ?? 0) + (v.downVotes ?? 0);
      out.push({
        universeId: g.id,
        placeId: g.rootPlaceId,
        name: g.name,
        description: g.description ?? "",
        creator: g.creator?.name,
        creatorType: g.creator?.type,
        genre: g.genre,
        genreL1: g.genre_l1,
        genreL2: g.genre_l2,
        playing: g.playing,
        visits: g.visits,
        favorites: g.favoritedCount,
        maxPlayers: g.maxPlayers,
        created: g.created,
        updated: g.updated,
        price: g.price,
        // Uncopylocked: its owner lets anyone open a copy in Studio, where every script and UI can be read.
        copyable: g.copyingAllowed === true,
        upVotes: v.upVotes ?? 0,
        downVotes: v.downVotes ?? 0,
        likeRatio: total ? v.upVotes / total : null,
      });
    }
  }
  return out;
}

export function gamePasses(universeId) {
  return pages(
    (c) => `https://apis.roblox.com/game-passes/v1/universes/${universeId}/game-passes?passView=Full&pageSize=100${c ? `&pageToken=${c}` : ""}`,
    (b) => ({
      items: (b.gamePasses ?? []).map((p) => ({
        id: p.id,
        name: p.displayName ?? p.name,
        description: p.displayDescription ?? "",
        price: p.price,
        forSale: p.isForSale,
        icon: p.displayIconImageAssetId,
        created: p.created,
        updated: p.updated,
      })),
      next: b.nextPageToken,
    }),
  );
}

export function developerProducts(universeId) {
  let page = 1;
  return pages(
    () => `https://apis.roblox.com/developer-products/v2/universes/${universeId}/developerproducts?limit=50&pageNumber=${page++}`,
    (b) => ({
      items: (b.developerProducts ?? []).map((p) => ({
        id: p.ProductId,
        name: p.displayName ?? p.Name,
        description: p.displayDescription ?? p.Description ?? "",
        price: p.PriceInRobux,
        forSale: p.IsForSale,
        icon: p.displayIcon ?? p.IconImageAssetId,
        created: p.Created,
        updated: p.Updated,
      })),
      next: b.FinalPage === false || (b.developerProducts ?? []).length === 50 ? String(page) : null,
    }),
  );
}

export function badges(universeId) {
  return pages(
    (c) => `https://badges.roblox.com/v1/universes/${universeId}/badges?limit=100&sortOrder=Asc${c ? `&cursor=${c}` : ""}`,
    (b) => ({
      items: (b.data ?? []).map((x) => ({
        id: x.id,
        name: x.displayName ?? x.name,
        description: x.displayDescription ?? x.description ?? "",
        enabled: x.enabled,
        created: x.created,
        updated: x.updated,
        awarded: x.statistics?.awardedCount,
        winRate: x.statistics?.winRatePercentage,
        icon: x.iconImageId,
      })),
      next: b.nextPageCursor,
    }),
  );
}

// Screenshot and video-thumbnail URLs from the game's page, and its icon.
export async function media(universeId) {
  const [shots, icon] = await Promise.all([
    get(`https://thumbnails.roblox.com/v1/games/multiget/thumbnails?universeIds=${universeId}&countPerUniverse=25&size=768x432&format=Png&defaults=false`),
    get(`https://thumbnails.roblox.com/v1/games/icons?universeIds=${universeId}&size=512x512&format=Png`),
  ]);
  return {
    screenshots: (shots.data?.[0]?.thumbnails ?? []).filter((t) => t.state === "Completed").map((t) => t.imageUrl),
    icon: icon.data?.[0]?.imageUrl ?? null,
  };
}

// Image URLs for asset ids (pass, product and badge icons), 100 at a time.
export async function assetIcons(assetIds, size = "150x150") {
  const out = {};
  const ids = [...new Set(assetIds.filter(Boolean))];
  for (let i = 0; i < ids.length; i += 100) {
    const body = await get(
      `https://thumbnails.roblox.com/v1/assets?assetIds=${ids.slice(i, i + 100).join(",")}&returnPolicy=PlaceHolder&size=${size}&format=Png`,
    );
    for (const t of body.data ?? []) if (t.state === "Completed") out[t.targetId] = t.imageUrl;
  }
  return out;
}

// The discover page's charts: which exist, and the games in one.
export async function sorts() {
  const body = await get("https://apis.roblox.com/explore-api/v1/get-sorts?sessionId=bloxkit&device=computer&country=all");
  return (body.sorts ?? [])
    .filter((s) => s.contentType === "Games")
    .map((s) => ({ id: s.sortId, name: s.sortDisplayName, count: (s.games ?? []).length }));
}

export async function sortContent(sortId) {
  const body = await get(
    `https://apis.roblox.com/explore-api/v1/get-sort-content?sessionId=bloxkit&sortId=${encodeURIComponent(sortId)}&device=computer&country=all`,
  );
  return (body.games ?? []).map((g) => ({ universeId: g.universeId, placeId: g.rootPlaceId, name: g.name, playing: g.playerCount }));
}
