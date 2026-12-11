#!/usr/bin/env node
// Research on live Roblox games and open-source Roblox code, for studying how other games do things (their UI,
// loop, progression, store) before designing ours. Everything is public: Roblox's web APIs without a login,
// YouTube through yt-dlp, Fandom wikis' MediaWiki API, GitHub's search API. Output goes to research/ (studies and
// data committed; downloaded media and clones git-ignored, since they're other people's work, for reference only).
// The `game-study` skill (.claude/skills/game-study) is the workflow that uses these.
//
//   npm run research -- game <name|place id|universe id|url> [--icons]   snapshot: stats, store, badges, media
//   npm run research -- charts [<sort>] [--genre <text>] [--limit 30]     the discover charts (list: no sort)
//   npm run research -- track <game>...                                    append a stats row per game to a CSV
//   npm run research -- benchmark [--per 15] [--sorts a,b] [--genre <text>]  store, badge and update stats across the charts
//   npm run research -- search <name>                                      find games by name
//   npm run research -- videos search "<query>" [--n 10] [--relevant]      YouTube videos, newest first
//   npm run research -- videos grab <id|url> --game <slug> [--every 10] [--at 1:23,4:56] [--keep]
//   npm run research -- wiki <fandom subdomain|url> --categories             what a wiki has
//   npm run research -- wiki <fandom subdomain|url> --game <slug> [--category <name>] [--limit 100]
//   npm run research -- repos "<query>" [--n 15] [--any] [--clone owner/name]  open-source Roblox code on GitHub
import { spawnSync } from "node:child_process";
import { appendFileSync, existsSync, mkdirSync, readFileSync, readdirSync, rmSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import * as R from "./research/roblox.mjs";
import { ROOT } from "./studio.mjs";

const OUT = join(ROOT, "research");
const today = () => new Date().toISOString().slice(0, 10);

export function slug(name) {
  return (
    name
      .replace(/\[[^\]]*\]|\([^)]*\)/g, " ") // "[UPD 3] Name (Beta)" → "Name"
      .normalize("NFKD")
      .replace(/[^\p{L}\p{N}]+/gu, "-")
      .replace(/^-+|-+$/g, "")
      .toLowerCase() || "game"
  );
}

const fmt = (n) => (n == null ? "–" : Number(n).toLocaleString("en-US"));
const day = (iso) => (iso ? iso.slice(0, 10) : "–");
const cell = (s) => String(s ?? "").replace(/\|/g, "\\|").replace(/\s+/g, " ").trim();

async function download(url, path) {
  const res = await fetch(url);
  if (!res.ok) throw new Error(`${url}: HTTP ${res.status}`);
  writeFileSync(path, Buffer.from(await res.arrayBuffer()));
}

function table(headers, rows) {
  return [`| ${headers.join(" | ")} |`, `| ${headers.map(() => "---").join(" | ")} |`, ...rows.map((r) => `| ${r.map(cell).join(" | ")} |`)].join("\n");
}

// Store items and badges by the month they appeared: the game's content history.
function timeline(items) {
  const months = {};
  for (const [kind, list] of Object.entries(items)) {
    for (const x of list) {
      const m = (x.created ?? "").slice(0, 7);
      if (!m) continue;
      (months[m] ??= []).push(`${kind}: ${x.name}${x.price != null ? ` (R$${x.price})` : ""}`);
    }
  }
  return Object.keys(months)
    .sort()
    .reverse()
    .map((m) => `- **${m}**: ${months[m].join("; ")}`)
    .join("\n");
}

async function gameCommand(query, { icons = false } = {}) {
  const universeId = await R.resolve(query);
  const [g] = await R.games([universeId]);
  if (!g) throw new Error(`no details for universe ${universeId}`);
  const [passes, products, badges, media] = await Promise.all([
    R.gamePasses(universeId).catch(() => []),
    R.developerProducts(universeId).catch(() => []),
    R.badges(universeId).catch(() => []),
    R.media(universeId).catch(() => ({ screenshots: [], icon: null })),
  ]);
  const date = today();
  const dir = join(OUT, slug(g.name));
  const mediaDir = join(dir, "media", date);
  mkdirSync(mediaDir, { recursive: true });
  const snapshot = { takenAt: new Date().toISOString(), game: g, passes, products, badges, media };
  writeFileSync(join(dir, `snapshot-${date}.json`), JSON.stringify(snapshot, null, 2) + "\n");

  const files = [];
  if (media.icon) {
    await download(media.icon, join(mediaDir, "icon.png"));
    files.push("icon.png");
  }
  for (const [i, url] of media.screenshots.entries()) {
    const name = `screenshot-${String(i + 1).padStart(2, "0")}.png`;
    await download(url, join(mediaDir, name)).catch(() => {});
    files.push(name);
  }
  if (icons) {
    const urls = await R.assetIcons([...passes, ...products, ...badges].map((x) => x.icon));
    for (const [kind, list] of [["pass", passes], ["product", products], ["badge", badges]]) {
      for (const x of list) {
        if (urls[x.icon]) await download(urls[x.icon], join(mediaDir, `${kind}-${x.id}.png`)).catch(() => {});
      }
    }
  }

  const passRows = [...passes].sort((a, b) => (a.price ?? 0) - (b.price ?? 0));
  const productRows = [...products].sort((a, b) => (a.price ?? 0) - (b.price ?? 0));
  const badgeRows = [...badges].sort((a, b) => (b.awarded ?? 0) - (a.awarded ?? 0));
  const md = `# ${g.name}: snapshot ${date}

Universe ${g.universeId}, place ${g.placeId} (https://www.roblox.com/games/${g.placeId}). By ${g.creator} (${g.creatorType}).
Genre: ${g.genreL1 ?? g.genre}${g.genreL2 ? ` / ${g.genreL2}` : ""}. Created ${day(g.created)}, updated ${day(g.updated)}.
${g.copyable ? "**Copyable (uncopylocked):** its owner lets anyone open a copy in Studio (Edit in Studio on its page), where the kit's Studio tools can read every script, UI and part." : "Copy-locked: only its public face (this page, videos, wiki) can be studied."}

| Playing now | Visits | Favourites | Likes | Like ratio | Max players |
| --- | --- | --- | --- | --- | --- |
| ${fmt(g.playing)} | ${fmt(g.visits)} | ${fmt(g.favorites)} | ${fmt(g.upVotes)} / ${fmt(g.downVotes)} | ${g.likeRatio == null ? "–" : (g.likeRatio * 100).toFixed(1) + "%"} | ${g.maxPlayers} |

## Description (often the update log)

${g.description.trim().split(/\r?\n/).filter((l) => l.trim()).map((l) => `> ${l.trim()}`).join("\n") || "> (none)"}

## Game passes (${passes.length})

${passes.length ? table(["Price (R$)", "Name", "Description", "For sale", "Created"], passRows.map((p) => [p.price ?? "–", p.name, p.description, p.forSale ? "yes" : "no", day(p.created)])) : "None."}

## Developer products (${products.length})

${products.length ? table(["Price (R$)", "Name", "Description", "For sale", "Created"], productRows.map((p) => [p.price ?? "–", p.name, p.description, p.forSale ? "yes" : "no", day(p.created)])) : "None."}

## Badges (${badges.length}), most awarded first: a rough progression funnel

${badges.length ? table(["Awarded", "Win rate", "Name", "Description", "Created"], badgeRows.map((b) => [fmt(b.awarded), b.winRate == null ? "–" : `${(b.winRate * 100).toFixed(2)}%`, b.name, b.description, day(b.created)])) : "None."}

## Content timeline (store items and badges by month added)

${timeline({ pass: passes, product: products, badge: badges }) || "–"}

## Media

${files.map((f) => `- media/${date}/${f}`).join("\n") || "None."}
`;
  writeFileSync(join(dir, `game-${date}.md`), md);
  console.log(`${g.name}: ${fmt(g.playing)} playing, ${fmt(g.visits)} visits, ${passes.length} passes, ${products.length} products, ${badges.length} badges, ${files.length} images`);
  console.log(`  ${join("research", slug(g.name), `game-${date}.md`)}`);
  return { dir, game: g };
}

async function chartsCommand(sortId, { genre, limit = 30 } = {}) {
  if (!sortId) {
    for (const s of await R.sorts()) console.log(`${s.id}: ${s.name} (${s.count})`);
    return;
  }
  const list = (await R.sortContent(sortId)).slice(0, 200);
  let details = await R.games(list.map((g) => g.universeId));
  if (genre) {
    const want = genre.toLowerCase();
    details = details.filter((g) => `${g.genre} ${g.genreL1} ${g.genreL2}`.toLowerCase().includes(want));
  }
  const order = Object.fromEntries(list.map((g, i) => [g.universeId, i]));
  details.sort((a, b) => order[a.universeId] - order[b.universeId]);
  const rows = details.slice(0, limit);
  mkdirSync(join(OUT, "charts"), { recursive: true });
  const file = join(OUT, "charts", `${today()}-${sortId}${genre ? `-${slug(genre)}` : ""}.md`);
  writeFileSync(
    file,
    `# ${sortId}${genre ? ` (genre contains "${genre}")` : ""}: ${today()}\n\n` +
      table(
        ["#", "Game", "Genre", "Playing", "Visits", "Like ratio", "Created", "Updated"],
        rows.map((g) => [order[g.universeId] + 1, `${g.name} (${g.universeId})${g.copyable ? " **copyable**" : ""}`, [g.genreL1, g.genreL2].filter(Boolean).join(" / "), fmt(g.playing), fmt(g.visits), g.likeRatio == null ? "–" : `${(g.likeRatio * 100).toFixed(0)}%`, day(g.created), day(g.updated)]),
      ) +
      "\n",
  );
  for (const g of rows.slice(0, 15)) console.log(`${String(order[g.universeId] + 1).padStart(3)}. ${g.name}  ${fmt(g.playing)} playing  ${[g.genreL1, g.genreL2].filter(Boolean).join(" / ")}`);
  console.log(`  ${file.replace(ROOT + "/", "")}`);
}

async function trackCommand(queries) {
  const ids = [];
  for (const q of queries) ids.push(await R.resolve(q));
  const file = join(OUT, "tracking.csv");
  mkdirSync(OUT, { recursive: true });
  const previous = {};
  if (existsSync(file)) {
    for (const line of readFileSync(file, "utf8").trim().split("\n").slice(1)) {
      const [, id, , playing, visits] = line.split(",");
      previous[id] = { playing: Number(playing), visits: Number(visits) };
    }
  } else {
    writeFileSync(file, "time,universeId,name,playing,visits,favorites,upVotes,downVotes\n");
  }
  const now = new Date().toISOString();
  for (const g of await R.games(ids)) {
    appendFileSync(file, [now, g.universeId, `"${g.name.replace(/"/g, "'")}"`, g.playing, g.visits, g.favorites, g.upVotes, g.downVotes].join(",") + "\n");
    const p = previous[g.universeId];
    console.log(`${g.name}: ${fmt(g.playing)} playing${p ? ` (was ${fmt(p.playing)}), +${fmt(g.visits - p.visits)} visits since last` : ""}`);
  }
}

// What the games at the top of the charts actually do with their store, badges and updates: the primary data the
// roblox-game-design skill's pricing and retention numbers are checked against. Each game is one row in the json;
// the md has the aggregates (percentiles, the price points used most, what kinds of pass sell) and the rows.
const PASS_KINDS = [
  ["VIP", /\bvip\b|premium|\bmvp\b/i],
  ["2x / multiplier", /\b\d+(\.\d+)?x\b|double|triple|multiplier/i],
  ["luck", /luck/i],
  ["speed / movement", /speed|fast|run|walk|jump|fly|coil|gravity|dash/i],
  ["auto", /\bauto/i],
  ["storage / slots", /slot|storage|backpack|inventory|capacity|equip|bag/i],
  ["skip / teleport", /skip|teleport|\btp\b|checkpoint/i],
  ["cosmetic", /trail|aura|tag|title|color|colour|skin|effect|emote|pet|glow|rainbow/i],
  ["radio / music", /radio|boombox|music/i],
  ["admin / commands", /admin|command|\bcmds?\b/i],
  ["starter / pack / bundle", /starter|pack|bundle|kit/i],
];

const pct = (xs, p) => {
  if (!xs.length) return null;
  const s = [...xs].sort((a, b) => a - b);
  return s[Math.min(s.length - 1, Math.floor((p / 100) * s.length))];
};
const spread = (xs) => (xs.length ? `${fmt(pct(xs, 10))} / ${fmt(pct(xs, 25))} / **${fmt(pct(xs, 50))}** / ${fmt(pct(xs, 75))} / ${fmt(pct(xs, 90))}` : "–");

async function benchmarkCommand({ sorts = ["top-playing-now", "top-revisited", "top-trending", "up-and-coming"], per = 15, genre } = {}) {
  const picked = new Map();
  for (const sortId of sorts) {
    let list = await R.sortContent(sortId);
    if (genre) {
      const details = Object.fromEntries((await R.games(list.map((g) => g.universeId))).map((g) => [g.universeId, g]));
      const want = genre.toLowerCase();
      list = list.filter((g) => `${details[g.universeId]?.genre} ${details[g.universeId]?.genreL1} ${details[g.universeId]?.genreL2}`.toLowerCase().includes(want));
    }
    list.slice(0, per).forEach((g, i) => {
      const seen = picked.get(g.universeId) ?? { universeId: g.universeId, charts: [] };
      seen.charts.push(`${sortId}#${i + 1}`);
      picked.set(g.universeId, seen);
    });
  }
  const details = Object.fromEntries((await R.games([...picked.keys()])).map((g) => [g.universeId, g]));
  const now = Date.now();
  const rows = [];
  for (const { universeId, charts } of picked.values()) {
    const g = details[universeId];
    if (!g) continue;
    process.stdout.write(`  ${g.name.slice(0, 50)}…`);
    // One after another: the APIs' rate limits are per IP.
    const passes = await R.gamePasses(universeId).catch(() => []);
    const products = await R.developerProducts(universeId).catch(() => []);
    const badges = await R.badges(universeId).catch(() => []);
    const onSale = (xs) => xs.filter((x) => x.forSale !== false && x.price > 0);
    const p = onSale(passes);
    const d = onSale(products);
    const b = badges.filter((x) => x.enabled !== false && x.winRate != null);
    rows.push({
      universeId,
      name: g.name,
      charts,
      genre: [g.genreL1, g.genreL2].filter(Boolean).join(" / "),
      playing: g.playing,
      visits: g.visits,
      favorites: g.favorites,
      likeRatio: g.likeRatio,
      maxPlayers: g.maxPlayers,
      ageDays: Math.round((now - Date.parse(g.created)) / 864e5),
      updatedDaysAgo: Math.round((now - Date.parse(g.updated)) / 864e5),
      passes: p.map((x) => ({ name: x.name, price: x.price })),
      products: d.map((x) => ({ name: x.name, price: x.price })),
      // The API's winRatePercentage is a fraction (1 = everyone); stored here as a percentage.
      badges: b.map((x) => ({ name: x.name, winRate: Math.round(x.winRate * 10000) / 100, awarded: x.awarded })),
    });
    console.log(` ${p.length} passes, ${d.length} products, ${b.length} badges`);
  }

  const passPrices = rows.flatMap((r) => r.passes.map((x) => x.price));
  const productPrices = rows.flatMap((r) => r.products.map((x) => x.price));
  // Each game counts once: a few games list hundreds of products and would swamp anything pooled by item.
  const median = (r, kind) => pct(r[kind].map((x) => x.price), 50);
  const common = (kind) =>
    Object.entries(
      rows.reduce((m, r) => {
        for (const price of new Set(r[kind].map((x) => x.price))) m[price] = (m[price] ?? 0) + 1;
        return m;
      }, {}),
    )
      .sort((a, b) => b[1] - a[1])
      .slice(0, 12)
      .map(([price, n]) => `R$${price} (${n})`)
      .join(", ");
  const edges = [[1, 49], [50, 99], [100, 199], [200, 399], [400, 799], [800, 1499], [1500, Infinity]];
  const share = (kind, lo, hi) => {
    const games = rows.filter((r) => r[kind].length);
    const total = games.reduce((sum, r) => sum + r[kind].filter((x) => x.price >= lo && x.price <= hi).length / r[kind].length, 0);
    return games.length ? `${Math.round((100 * total) / games.length)}%` : "–";
  };
  const withPasses = rows.filter((r) => r.passes.length);
  const withProducts = rows.filter((r) => r.products.length);
  const withBadges = rows.filter((r) => r.badges.length);
  const kinds = PASS_KINDS.map(([kind, re]) => {
    const hits = rows.filter((r) => r.passes.some((x) => re.test(x.name)));
    const prices = rows.flatMap((r) => r.passes.filter((x) => re.test(x.name)).map((x) => x.price));
    return [kind, `${hits.length} of ${rows.length}`, prices.length ? `R$${fmt(pct(prices, 50))}` : "–", prices.length ? `R$${fmt(pct(prices, 25))}–${fmt(pct(prices, 75))}` : "–"];
  });
  // Badge funnels: the most-earned badge (usually "welcome" or the first milestone) against the rest.
  const funnel = withBadges.map((r) => {
    const rates = r.badges.map((x) => x.winRate).sort((a, b) => b - a);
    return { name: r.name, top: rates[0], second: rates[1], median: pct(rates, 50), count: rates.length };
  });
  const by = (chart) => rows.filter((r) => r.charts.some((c) => c.startsWith(chart)));

  const date = today();
  const dir = join(OUT, "benchmarks");
  mkdirSync(dir, { recursive: true });
  writeFileSync(join(dir, `${date}${genre ? `-${slug(genre)}` : ""}.json`), JSON.stringify({ date, sorts, per, genre: genre ?? null, games: rows }, null, 1));
  const md = `# Chart benchmark${genre ? ` (genre contains "${genre}")` : ""}: ${date}

The top ${per} of ${sorts.join(", ")}: ${rows.length} games. Public data only (Roblox's web APIs), so it shows what
games **offer**, not what sells: no revenue, conversion or retention figures exist publicly. Prices are in Robux;
spreads read p10 / p25 / **median** / p75 / p90. Made by \`npm run research -- benchmark\`; the rows are in the json.

## Store

| | Game passes | Developer products |
| --- | --- | --- |
| Games that sell any | ${withPasses.length} of ${rows.length} | ${withProducts.length} of ${rows.length} |
| Items per game (those that sell) | ${spread(withPasses.map((r) => r.passes.length))} | ${spread(withProducts.map((r) => r.products.length))} |
| Median item price per game | ${spread(withPasses.map((r) => median(r, "passes")))} | ${spread(withProducts.map((r) => median(r, "products")))} |
| Cheapest item per game | ${spread(withPasses.map((r) => Math.min(...r.passes.map((x) => x.price))))} | ${spread(withProducts.map((r) => Math.min(...r.products.map((x) => x.price))))} |
| Dearest item per game | ${spread(withPasses.map((r) => Math.max(...r.passes.map((x) => x.price))))} | ${spread(withProducts.map((r) => Math.max(...r.products.map((x) => x.price))))} |
| Price points used most (games using it) | ${common("passes")} | ${common("products")} |

Price bands: the share of a game's items in each band, averaged over the games (each game weighs the same).
Product counts stop at 500 (the tool's page limit), so "500" means 500 or more.

${table(["Band (R$)", "Passes", "Products"], edges.map(([lo, hi]) => [`${lo}–${hi === Infinity ? "" : hi}`, share("passes", lo, hi), share("products", lo, hi)]))}

What kinds of pass the top games sell (by name; a pass can count in more than one kind):

${table(["Kind", "Games selling one", "Median price", "Middle half"], kinds)}

## Badges

${withBadges.length} of ${rows.length} games have badges; badges per game ${spread(withBadges.map((r) => r.badges.length))}.
Win rate is Roblox's own badge figure: undocumented, roughly earners over players, and known to be rough (DevForum
threads say so). Read it as a relative funnel, not exact shares: the most-earned badge is about how many players reach
the first milestone, the median how deep the typical goal sits. Many games give a "welcome" badge, which reads near 100%.

| | Most-earned badge | Second | Median badge |
| --- | --- | --- | --- |
| Win rate (%) | ${spread(funnel.map((f) => f.top))} | ${spread(funnel.map((f) => f.second).filter((x) => x != null))} | ${spread(funnel.map((f) => f.median))} |

## Freshness and reception

| | All | Top Revisited | Up-and-Coming |
| --- | --- | --- | --- |
| Days since last update | ${spread(rows.map((r) => r.updatedDaysAgo))} | ${spread(by("top-revisited").map((r) => r.updatedDaysAgo))} | ${spread(by("up-and-coming").map((r) => r.updatedDaysAgo))} |
| Updated in the last 7 days | ${rows.filter((r) => r.updatedDaysAgo <= 7).length} of ${rows.length} | ${by("top-revisited").filter((r) => r.updatedDaysAgo <= 7).length} of ${by("top-revisited").length} | ${by("up-and-coming").filter((r) => r.updatedDaysAgo <= 7).length} of ${by("up-and-coming").length} |
| Game age (days) | ${spread(rows.map((r) => r.ageDays))} | ${spread(by("top-revisited").map((r) => r.ageDays))} | ${spread(by("up-and-coming").map((r) => r.ageDays))} |
| Like ratio (%) | ${spread(rows.filter((r) => r.likeRatio != null).map((r) => Math.round(r.likeRatio * 100)))} | ${spread(by("top-revisited").filter((r) => r.likeRatio != null).map((r) => Math.round(r.likeRatio * 100)))} | ${spread(by("up-and-coming").filter((r) => r.likeRatio != null).map((r) => Math.round(r.likeRatio * 100)))} |
| Server size | ${spread(rows.map((r) => r.maxPlayers))} | ${spread(by("top-revisited").map((r) => r.maxPlayers))} | ${spread(by("up-and-coming").map((r) => r.maxPlayers))} |

## Games

${table(
  ["Game", "Charts", "Genre", "Playing", "Like", "Updated", "Passes (R$ min–max)", "Products (R$ min–max)", "Badges (top %)"],
  rows.map((r) => [
    `${r.name} (${r.universeId})`,
    r.charts.join(" "),
    r.genre,
    fmt(r.playing),
    r.likeRatio == null ? "–" : `${Math.round(r.likeRatio * 100)}%`,
    `${r.updatedDaysAgo}d ago`,
    r.passes.length ? `${r.passes.length} (${Math.min(...r.passes.map((x) => x.price))}–${Math.max(...r.passes.map((x) => x.price))})` : "0",
    r.products.length ? `${r.products.length} (${Math.min(...r.products.map((x) => x.price))}–${Math.max(...r.products.map((x) => x.price))})` : "0",
    r.badges.length ? `${r.badges.length} (${Math.max(...r.badges.map((x) => x.winRate))}%)` : "0",
  ]),
)}
`;
  const file = join(dir, `${date}${genre ? `-${slug(genre)}` : ""}.md`);
  writeFileSync(file, md);
  console.log(`${rows.length} games; median pass R$${fmt(pct(passPrices, 50))}, median product R$${fmt(pct(productPrices, 50))} (pooled)`);
  console.log(`  ${file.replace(ROOT + "/", "")}`);
}

// yt-dlp, with the player client that avoids most "confirm you're not a bot" checks, one request at a time.
function ytdlp(args) {
  const res = spawnSync("yt-dlp", ["--no-warnings", "--extractor-args", "youtube:player_client=web_embedded,mweb,default", ...args], {
    encoding: "utf8",
    maxBuffer: 64 * 1024 * 1024,
  });
  if (res.status !== 0) throw new Error(`yt-dlp: ${(res.stderr || res.stdout).trim().split("\n").slice(-3).join(" ")}`);
  return res.stdout;
}

// Newest first (YouTube's own sort-by-upload-date), or with --relevant the usual ranking.
function videosSearch(query, n = 10, relevant = false) {
  const url = `https://www.youtube.com/results?search_query=${encodeURIComponent(query)}${relevant ? "" : "&sp=CAI%253D"}`;
  const out = ytdlp(["--flat-playlist", "--playlist-end", String(n), "--print", "%(id)s\t%(duration_string)s\t%(view_count)s\t%(channel)s\t%(title)s", url]);
  for (const line of out.trim().split("\n").filter(Boolean)) {
    const [id, duration, views, channel, title] = line.split("\t");
    console.log(`${String(duration).padStart(8)}  ${fmt(Number(views) || null).padStart(11)} views  ${id}  ${channel}: ${title}`);
  }
}

const hms = (s) => `${String(Math.floor(s / 60)).padStart(2, "0")}${String(Math.floor(s % 60)).padStart(2, "0")}`;
const seconds = (t) => t.split(":").reduce((a, b) => a * 60 + Number(b), 0);

// A video's transcript (from its subtitles), contact sheets (one frame every `every` s, 4×4 per sheet) and stills.
function videosGrab(ref, { game, every = 10, at = [], keep = false }) {
  if (!game) throw new Error("--game <slug> is required (the study folder under research/)");
  const id = ref.match(/(?:v=|youtu\.be\/|shorts\/)([\w-]{11})/)?.[1] ?? ref;
  const dir = join(OUT, game, "videos", id);
  mkdirSync(dir, { recursive: true });
  const info = JSON.parse(ytdlp(["--skip-download", "-J", `https://www.youtube.com/watch?v=${id}`]));
  ytdlp([
    "-f", "bv*[height<=480][ext=mp4]+ba[ext=m4a]/b[height<=480]/b",
    "--merge-output-format", "mp4",
    "--write-auto-subs", "--write-subs", "--sub-langs", "en.*,en", "--sub-format", "vtt",
    "-o", join(dir, "video.%(ext)s"),
    `https://www.youtube.com/watch?v=${id}`,
  ]);
  const video = join(dir, "video.mp4");
  // Transcript: one [m:ss] line per subtitle cue. Auto-captions roll (each cue repeats the line before it, then
  // adds one), so only a cue's last line is new.
  const vtt = readdirSync(dir).find((f) => f.endsWith(".vtt"));
  let transcript = "";
  if (vtt) {
    const lines = [];
    let last = "";
    for (const block of readFileSync(join(dir, vtt), "utf8").split(/\n\n+/)) {
      const time = block.match(/(\d\d):(\d\d):(\d\d)\.\d+ -->/);
      if (!time) continue;
      const cue = block.split("\n").slice(1).map((l) => l.replace(/<[^>]+>/g, "").trim()).filter(Boolean);
      const fresh = cue[cue.length - 1];
      if (!fresh || fresh === last) continue;
      last = fresh;
      lines.push(`[${Number(time[1]) * 60 + Number(time[2])}:${time[3]}] ${fresh}`);
    }
    transcript = lines.join("\n");
    writeFileSync(join(dir, "transcript.txt"), transcript + "\n");
  }
  for (const f of readdirSync(dir)) if (f.endsWith(".vtt")) rmSync(join(dir, f));
  // Contact sheets: 16 frames each, named by the seconds they cover; tile k is at start + k × every.
  const duration = info.duration ?? 0;
  const perSheet = 16 * every;
  const sheets = [];
  for (let start = 0; start < duration; start += perSheet) {
    const name = `sheet-${hms(start)}-${hms(Math.min(start + perSheet, duration))}.jpg`;
    spawnSync("ffmpeg", ["-hide_banner", "-loglevel", "error", "-y", "-ss", String(start), "-t", String(perSheet), "-i", video, "-vf", `fps=1/${every},scale=320:-2,tile=4x4`, "-frames:v", "1", join(dir, name)]);
    sheets.push(name);
  }
  // Stills at chosen moments, full size.
  for (const t of at) {
    spawnSync("ffmpeg", ["-hide_banner", "-loglevel", "error", "-y", "-ss", String(seconds(t)), "-i", video, "-frames:v", "1", join(dir, `still-${hms(seconds(t))}.jpg`)]);
  }
  writeFileSync(
    join(dir, "README.md"),
    `# ${info.title}\n\n${info.channel}, ${info.upload_date?.replace(/(\d{4})(\d\d)(\d\d)/, "$1-$2-$3")}, ${info.duration_string}, ${fmt(info.view_count)} views. https://www.youtube.com/watch?v=${id}\n\n` +
      `Sheets: 4×4 tiles, one every ${every} s, left to right then down; a sheet named sheet-MMSS-MMSS starts at its first time.\n\n` +
      sheets.map((s) => `- ${s}`).join("\n") + `\n\nTranscript: ${transcript ? "transcript.txt" : "none (no English subtitles)"}\n\n## Description\n\n${(info.description ?? "").slice(0, 3000)}\n`,
  );
  if (!keep) rmSync(video, { force: true });
  console.log(`${info.title} (${info.duration_string}): ${sheets.length} sheets, ${at.length} stills, transcript ${transcript ? `${transcript.split("\n").length} lines` : "none"}`);
  console.log(`  ${dir.replace(ROOT + "/", "")}`);
}

async function wikiCommand(ref, { game, category, limit = 100, categories = false }) {
  const host = ref.includes(".") ? new URL(ref.startsWith("http") ? ref : `https://${ref}`).host : `${ref}.fandom.com`;
  const api = `https://${host}/api.php`;
  if (categories) {
    // Which categories exist (and how big), to pick what to crawl.
    const body = await R.get(`${api}?action=query&format=json&list=allcategories&aclimit=500&acprop=size&acmin=3`);
    for (const c of body.query?.allcategories ?? []) console.log(`${String(c.pages ?? c.size).padStart(5)}  ${c["*"]}`);
    return;
  }
  if (!game) throw new Error("--game <slug> is required");
  const titles = [];
  let cont = "";
  while (titles.length < limit) {
    const list = category
      ? `list=categorymembers&cmtitle=${encodeURIComponent("Category:" + category)}&cmlimit=100&cmnamespace=0${cont ? `&cmcontinue=${cont}` : ""}`
      : `list=allpages&aplimit=100&apnamespace=0${cont ? `&apcontinue=${encodeURIComponent(cont)}` : ""}`;
    const body = await R.get(`${api}?action=query&format=json&${list}`);
    titles.push(...(body.query?.categorymembers ?? body.query?.allpages ?? []).map((p) => p.title));
    cont = body.continue?.cmcontinue ?? body.continue?.apcontinue;
    if (!cont) break;
  }
  const dir = join(OUT, game, "wiki");
  mkdirSync(dir, { recursive: true });
  const index = [];
  for (const title of titles.slice(0, limit)) {
    const body = await R.get(`${api}?action=parse&format=json&prop=text&redirects=1&page=${encodeURIComponent(title)}`);
    const text = (body.parse?.text?.["*"] ?? "")
      .replace(/<(script|style)[\s\S]*?<\/\1>/g, "")
      .replace(/<\/(p|div|li|tr|h\d)>/g, "\n")
      .replace(/<br\s*\/?>/g, "\n")
      .replace(/<[^>]+>/g, "")
      .replace(/&nbsp;/g, " ")
      .replace(/&amp;/g, "&")
      .replace(/&#\d+;/g, "")
      // Formula markup (MathML fallbacks) and the whitespace-only lines tables leave behind.
      .replace(/\{\\(text|display)style[^}]*\}/g, "")
      .split("\n")
      .map((l) => l.replace(/\s+/g, " ").trim())
      .filter((l, i, all) => l.length > 1 || (l === "" && all[i - 1] !== ""))
      .join("\n")
      .trim();
    const file = `${slug(title)}.md`;
    writeFileSync(join(dir, file), `# ${title}\n\nhttps://${host}/wiki/${encodeURIComponent(title.replace(/ /g, "_"))}\n\n${text}\n`);
    index.push(`- [${title}](${file})`);
  }
  writeFileSync(join(dir, "index.md"), `# ${host}${category ? `: ${category}` : ""} (${today()})\n\nFan-edited: check numbers against videos.\n\n${index.join("\n")}\n`);
  console.log(`${index.length} pages from ${host}${category ? ` (${category})` : ""} → ${dir.replace(ROOT + "/", "")}`);
}

// Open-source Roblox code. By default only Luau repositories (game code, not the macros, bots and exploit scripts
// a plain "roblox" search turns up); --any searches everything.
async function reposCommand(query, { n = 15, clone, any = false } = {}) {
  if (clone) {
    const target = join(OUT, "repos", clone.replace("/", "-"));
    if (existsSync(target)) rmSync(target, { recursive: true, force: true });
    mkdirSync(join(OUT, "repos"), { recursive: true });
    const res = spawnSync("git", ["clone", "--depth", "1", `https://github.com/${clone}.git`, target], { encoding: "utf8" });
    if (res.status !== 0) throw new Error(res.stderr.trim());
    const rojo = existsSync(join(target, "default.project.json"));
    const luau = spawnSync("sh", ["-c", `find "${target}" -name "*.lua*" -not -path "*/.git/*" | wc -l`], { encoding: "utf8" }).stdout.trim();
    console.log(`${clone} → ${target.replace(ROOT + "/", "")} (${luau} Luau files${rojo ? ", a Rojo project" : ""}). Read its LICENSE before reusing any code.`);
    return;
  }
  const q = encodeURIComponent(any ? `${query} roblox` : `${query} language:Luau`);
  const body = await R.get(`https://api.github.com/search/repositories?q=${q}&sort=stars&order=desc&per_page=${n}`);
  for (const r of body.items ?? []) {
    console.log(`${String(r.stargazers_count).padStart(6)}★  ${r.full_name.padEnd(40)} ${r.pushed_at.slice(0, 10)}  ${r.license?.spdx_id ?? "no license"}  ${(r.description ?? "").slice(0, 90)}`);
  }
  console.log(`${body.total_count ?? 0} repositories; --clone owner/name to read one (into research/repos/, git-ignored)`);
}

function flags(args) {
  const out = { _: [] };
  for (let i = 0; i < args.length; i++) {
    if (args[i].startsWith("--")) {
      const key = args[i].slice(2);
      const next = args[i + 1];
      if (next === undefined || next.startsWith("--")) out[key] = true;
      else {
        out[key] = next;
        i++;
      }
    } else out._.push(args[i]);
  }
  return out;
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const [cmd, ...rest] = process.argv.slice(2);
  const f = flags(rest);
  try {
    if (cmd === "game") await gameCommand(f._.join(" "), { icons: !!f.icons });
    else if (cmd === "charts") await chartsCommand(f._[0], { genre: f.genre, limit: Number(f.limit ?? 30) });
    else if (cmd === "track") await trackCommand(f._);
    else if (cmd === "benchmark") await benchmarkCommand({ sorts: f.sorts ? String(f.sorts).split(",") : undefined, per: Number(f.per ?? 15), genre: f.genre });
    else if (cmd === "search") {
      const found = await R.search(f._.join(" "), Number(f.n ?? 20));
      const details = Object.fromEntries((await R.games(found.map((g) => g.universeId))).map((g) => [g.universeId, g]));
      for (const g of found) console.log(`${g.universeId}  place ${g.placeId}  ${fmt(g.playing)} playing  ${details[g.universeId]?.copyable ? "COPYABLE  " : ""}${g.name}`);
    }
    else if (cmd === "videos" && f._[0] === "search") videosSearch(f._.slice(1).join(" "), Number(f.n ?? 10), !!f.relevant);
    else if (cmd === "videos" && f._[0] === "grab") videosGrab(f._[1], { game: f.game, every: Number(f.every ?? 10), at: f.at ? String(f.at).split(",") : [], keep: !!f.keep });
    else if (cmd === "wiki") await wikiCommand(f._[0], { game: f.game, category: f.category, limit: Number(f.limit ?? 100), categories: !!f.categories });
    else if (cmd === "repos") await reposCommand(f._.join(" "), { n: Number(f.n ?? 15), clone: f.clone, any: !!f.any });
    else {
      console.error(readFileSync(fileURLToPath(import.meta.url), "utf8").split("\n").filter((l) => l.startsWith("//   ")).join("\n"));
      process.exitCode = 2;
    }
  } catch (e) {
    console.error(e.message);
    process.exitCode = 1;
  }
}
