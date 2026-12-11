#!/usr/bin/env node
// A live game's numbers from Roblox's Open Cloud Analytics (Query API, beta; Benchmarks, experimental), read against
// similar games and turned into what to look at next. The API is described in
// .claude/skills/roblox-launch/references/analytics-api.md; the playbook that uses this is the roblox-launch skill.
// Needs an API key with universe.analytics:read for the game: ROBLOX_API_KEY in .env at the repo root (git-ignored)
// or the environment. The game is games/<game>, whose game.json place.universeId says which universe.
//
//   npm run stats -- games/<game> [--days 28]          the scorecard: retention, playtime, money, Home signals,
//                                                      stability, each against benchmarks, with what to fix first;
//                                                      saved to research/stats/<game>/<date>.md and .json
//   npm run stats -- games/<game> --funnel [<name>]    the onboarding (or a named) funnel, step by step
//   npm run stats -- games/<game> --platforms          D1, playtime and FPS by platform
//   npm run stats -- games/<game> --economy            coins earned and spent, by transaction type
//   npm run stats -- games/<game> --metric <Metric> [--breakdown <Dim>] [--granularity OneDay] [--filter Dim=a,b]
//                                                      any metric (names: the reference above), as a table
//   add --json to print the raw result instead of a table.
import { existsSync, mkdirSync, readFileSync, readdirSync, writeFileSync } from "node:fs";
import { basename, join } from "node:path";
import { fileURLToPath } from "node:url";
import { ROOT } from "./studio.mjs";

const API = "https://apis.roblox.com";
const DAY = 86400000;

// --- The client --------------------------------------------------------------------------------------------------

// The API key: ROBLOX_API_KEY from the environment, else from .env at the repo root.
export function apiKey(env = process.env, root = ROOT) {
  if (env.ROBLOX_API_KEY) return env.ROBLOX_API_KEY;
  const file = join(root, ".env");
  if (!existsSync(file)) return null;
  const line = readFileSync(file, "utf8")
    .split("\n")
    .find((l) => /^\s*ROBLOX_API_KEY\s*=/.test(l));
  return line ? line.split("=").slice(1).join("=").trim().replace(/^["']|["']$/g, "") : null;
}

// A day at midnight UTC, `daysAgo` before today, as RFC 3339.
export function dayStart(daysAgo, now = Date.now()) {
  const d = new Date(Math.floor(now / DAY) * DAY - daysAgo * DAY);
  return d.toISOString().replace(".000Z", "Z");
}

export function client({ key, universeId, fetchImpl = fetch, wait = (ms) => new Promise((r) => setTimeout(r, ms)) }) {
  if (!key) throw new Error(MISSING_KEY);
  if (!universeId) throw new Error("no universe id: set place.universeId in the game's game.json");
  async function call(method, url, body) {
    for (let attempt = 1; ; attempt++) {
      const res = await fetchImpl(url, {
        method,
        headers: { "x-api-key": key, "content-type": "application/json" },
        body: body ? JSON.stringify(body) : undefined,
      });
      if (res.status === 429 && attempt < 5) {
        await wait(1500 * attempt);
        continue;
      }
      const text = await res.text();
      let json;
      try {
        json = JSON.parse(text);
      } catch {
        json = { message: text };
      }
      if (res.status === 401 || res.status === 403) {
        throw new Error(`HTTP ${res.status}: the API key can't read this game's analytics (${json.message ?? text}). ${MISSING_KEY}`);
      }
      if (res.status >= 400) throw new Error(`HTTP ${res.status} from ${url}: ${json.message ?? text}`);
      return json;
    }
  }
  // Runs a query, polling the operation until it's done. Returns the series: [{ breakdowns, dataPoints }].
  async function operation(first) {
    let op = first;
    for (let i = 0; !op.done; i++) {
      if (i > 60) throw new Error(`still running after ${i} polls: ${op.path}`);
      await wait(Math.min(1000 * (i + 1), 5000));
      op = await call("GET", `${API}/analytics-query-api/${op.path}`);
    }
    if (op.error) throw new Error(`analytics error ${op.error.code}: ${op.error.message}`);
    return op.response?.values ?? [];
  }
  return {
    async query({ metric, granularity = "OneDay", start, end, breakdown, filter, limit }) {
      const body = { metric, granularity, startTime: start, endTime: end };
      if (breakdown?.length) body.breakdown = breakdown;
      if (filter?.length) body.filter = filter;
      if (limit) body.limit = limit;
      return operation(await call("POST", `${API}/analytics-query-api/v1/universes/${universeId}/metrics`, body));
    },
    async dimensionValues({ metric, dimensions, start, end, filter }) {
      const body = { metric, dimensions, startTime: start, endTime: end };
      if (filter?.length) body.filter = filter;
      return operation(await call("POST", `${API}/analytics-query-api/v1/universes/${universeId}/dimension-values`, body));
    },
    // Percentiles of similar games: { p10?, p50?, p90?, type, objective } (nulls when Roblox has none, e.g. under
    // 100 DAU). `end` is inclusive here, unlike the Query API.
    async benchmark({ metric, start, end, type }) {
      const body = { metric, startTime: start, endTime: end };
      if (type) body.benchmarkType = type;
      const json = await call("POST", `${API}/analytics-benchmark/v1/universes/${universeId}/benchmarks`, body);
      return readBenchmark(json);
    },
  };
}

const MISSING_KEY =
  "Make an Open Cloud API key (Creator Dashboard > Credentials > API Keys) with this game under Access Permissions " +
  "and the universe-analytics system's universe.analytics:read operation, then put ROBLOX_API_KEY=<key> in .env at " +
  "the repo root (it's git-ignored).";

// --- Reading results ---------------------------------------------------------------------------------------------

// The mean of a series' points, leaving out ones Roblox marks as too small to trust. null when there are none.
export function mean(points) {
  const usable = (points ?? []).filter((p) => p.status !== "NotStatisticallySignificant" && typeof p.value === "number");
  if (!usable.length) return null;
  return usable.reduce((s, p) => s + p.value, 0) / usable.length;
}

export function readBenchmark(json) {
  const out = { p10: null, p50: null, p90: null, type: null, objective: json?.objective ?? null };
  for (const series of json?.result?.values ?? []) {
    const pct = series.breakdownValue?.find((b) => b.dimension === "Percentile")?.value;
    const value = mean(series.dataPoints);
    if (pct && value != null) out[`p${pct}`] = value;
    out.type ??= series.dataPoints?.[0]?.metadata?.benchmarkType ?? null;
  }
  return out;
}

// Where a value sits against similar games: "top" (past p90), "ok" (p50 to p90), "low" (under p50), or null when
// there's nothing to compare with. Metrics where lower is better (bounce, crashes) are read the other way round.
export function verdict(value, bench, lowerIsBetter = false) {
  if (value == null || !bench || bench.p50 == null) return null;
  const better = (a, b) => (lowerIsBetter ? a <= b : a >= b);
  if (bench.p90 != null && better(value, bench.p90)) return "top";
  if (bench.p10 != null && lowerIsBetter && better(value, bench.p10)) return "top";
  return better(value, bench.p50) ? "ok" : "low";
}

// --- The scorecard -----------------------------------------------------------------------------------------------

// Each line: the metric, how to show it, where it falls when Roblox has no benchmark (GameAnalytics' Roblox medians,
// .claude/skills/roblox-game-design/references/f2p-analysts.md), and what to look at when it's low.
export const SCORECARD = [
  { metric: "DailyActiveUsers", label: "Daily active users", unit: "count" },
  { metric: "ForwardD1Retention", label: "Day 1 retention", unit: "pct", median: 0.103, fix: "first session: npm run stats -- --funnel, then roblox-game-design §2 (first 30 s, first 5 min)" },
  { metric: "ForwardD7Retention", label: "Day 7 retention", unit: "pct", median: 0.016, fix: "progression: a goal a session away and a week away (roblox-game-design §4, §5)" },
  { metric: "ForwardD30Retention", label: "Day 30 retention", unit: "pct", median: 0.005, fix: "updates and social systems: weekly updates, events (roblox-launch, live ops)" },
  { metric: "AveragePlayTimeMinutesPerDAU", label: "Playtime per player (min)", unit: "min", fix: "the core loop and session goals (roblox-game-design §1, §4)" },
  { metric: "AverageSessionLengthMinutes", label: "Session length (min)", unit: "min", median: 9.8, fix: "what ends sessions early: funnel, deaths, a missing next goal" },
  { metric: "RFYPlayThroughRate", label: "Home play-through rate", unit: "pct", fix: "the thumbnail and icon: npm run thumbnails, then a thumbnail experiment" },
  { metric: "RFYDuration0To60", label: "Leave within 60 s of first play", unit: "pct", lowerIsBetter: true, fix: "load time and the first 30 s: what's on screen at spawn, a reward right away" },
  { metric: "PayingUsersCVR", label: "Payer conversion (daily)", unit: "pct", fix: "an impulse item under R$50 and offers at natural moments (roblox-game-design §6)" },
  { metric: "AverageRevenuePerUser", label: "Robux per daily player", unit: "num" },
  { metric: "DailyRevenue", label: "Robux per day", unit: "count" },
  { metric: "ClientCrashRate15m", label: "Client crash rate", unit: "pct", lowerIsBetter: true, fix: "crashes: roblox-performance, phones first" },
  { metric: "ClientFpsP10", label: "FPS (worst 10%)", unit: "num", fix: "frame rate on weak devices: npm run playtest -- --client tools/checks/scene.client.luau" },
];

export function format(value, unit) {
  if (value == null) return "–";
  if (unit === "pct") return `${(value * 100).toFixed(value < 0.1 ? 1 : 0)}%`;
  if (unit === "count") return Math.round(value).toLocaleString("en-US");
  return value.toFixed(value < 10 ? 1 : 0);
}

const MARK = { top: "top", ok: "ok", low: "LOW" };

async function scorecard(api, game, days) {
  const start = dayStart(days);
  const end = dayStart(0);
  const benchEnd = dayStart(1);
  const rows = [];
  for (const line of SCORECARD) {
    let value = null;
    let bench = null;
    let note = "";
    try {
      const series = await api.query({ metric: line.metric, granularity: "OneDay", start, end });
      value = mean(series[0]?.dataPoints);
    } catch (e) {
      note = e.message.slice(0, 80);
    }
    try {
      bench = await api.benchmark({ metric: line.metric, start, end: benchEnd });
    } catch {
      bench = null; // not every metric has benchmarks
    }
    let mark = verdict(value, bench, line.lowerIsBetter);
    let against = bench?.p50 != null ? `p50 ${format(bench.p50, line.unit)} · p90 ${format(bench.p90, line.unit)}` : "";
    if (!mark && value != null && line.median != null) {
      mark = verdict(value, { p50: line.median }, line.lowerIsBetter);
      against = `Roblox median ${format(line.median, line.unit)} (GameAnalytics)`;
    }
    rows.push({ ...line, value, bench, mark, against, note });
  }
  const date = new Date().toISOString().slice(0, 10);
  const dir = join(ROOT, "research", "stats", basename(game));
  mkdirSync(dir, { recursive: true });
  const previous = readdirSync(dir)
    .filter((f) => f.endsWith(".json") && !f.startsWith(date))
    .sort()
    .pop();
  const before = previous ? JSON.parse(readFileSync(join(dir, previous), "utf8")) : null;
  const was = Object.fromEntries((before?.rows ?? []).map((r) => [r.metric, r.value]));
  writeFileSync(join(dir, `${date}.json`), JSON.stringify({ date, days, rows }, null, 1));
  const lows = rows.filter((r) => r.mark === "low" && r.fix);
  const md = `# ${basename(game)}: the last ${days} days, ${date}

From Roblox's Analytics Query API (beta), daily values averaged; "against" is Roblox's benchmark of similar games
(p50 and p90) where it has one, else GameAnalytics' Roblox median. Made by \`npm run stats -- ${game}\`.

| Metric | Value | Against | | Change since ${previous ? previous.replace(".json", "") : "–"} |
| --- | --- | --- | --- | --- |
${rows.map((r) => `| ${r.label} | ${format(r.value, r.unit)} | ${r.against || r.note || "no benchmark"} | ${MARK[r.mark] ?? ""} | ${was[r.metric] != null && r.value != null ? format(r.value - was[r.metric], r.unit) : ""} |`).join("\n")}

## Fix first

${lows.length ? lows.map((r, i) => `${i + 1}. **${r.label}** is under similar games: ${r.fix}.`).join("\n") : "Nothing is under similar games (or there's not enough data yet: Roblox benchmarks need about 100 DAU)."}
`;
  writeFileSync(join(dir, `${date}.md`), md);
  return { md, file: join("research", "stats", basename(game), `${date}.md`) };
}

function table(headers, rows) {
  const widths = headers.map((h, i) => Math.max(h.length, ...rows.map((r) => String(r[i]).length)));
  const line = (r) => r.map((c, i) => String(c).padEnd(widths[i])).join("  ");
  return [line(headers), line(widths.map((w) => "-".repeat(w))), ...rows.map(line)].join("\n");
}

// A query's series as rows: one per breakdown value, its mean and its last point.
function seriesTable(series, unit = "num") {
  return table(
    ["Breakdown", "Mean", "Last", "Points"],
    series.map((s) => [
      s.breakdowns?.map((b) => b.displayValue ?? b.value).join(" / ") || "(all)",
      format(mean(s.dataPoints), unit),
      format(s.dataPoints?.at(-1)?.value ?? null, unit),
      s.dataPoints?.length ?? 0,
    ]),
  );
}

function flags(args) {
  const out = { _: [] };
  for (let i = 0; i < args.length; i++) {
    if (args[i].startsWith("--")) {
      const next = args[i + 1];
      if (next === undefined || next.startsWith("--")) out[args[i].slice(2)] = true;
      else out[args[i++].slice(2)] = next;
    } else out._.push(args[i]);
  }
  return out;
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const f = flags(process.argv.slice(2));
  const game = f._[0];
  try {
    if (!game || !existsSync(join(ROOT, game, "game.json"))) {
      console.error(readFileSync(fileURLToPath(import.meta.url), "utf8").split("\n").filter((l) => l.startsWith("//   ")).join("\n"));
      process.exit(2);
    }
    const universeId = JSON.parse(readFileSync(join(ROOT, game, "game.json"), "utf8")).place?.universeId;
    const api = client({ key: apiKey(), universeId });
    const days = Number(f.days ?? 28);
    const start = dayStart(days);
    const end = dayStart(0);
    const out = (series, unit) => console.log(f.json ? JSON.stringify(series, null, 1) : seriesTable(series, unit));
    if (f.funnel) {
      const name = f.funnel === true ? "Onboarding" : f.funnel;
      const filter = [{ dimension: "FunnelName", values: [name], operation: "In" }];
      const [completion, users] = await Promise.all([
        api.query({ metric: "FunnelUserStepCompletionRate", granularity: "None", start, end, breakdown: ["FunnelStep"], filter }),
        api.query({ metric: "FunnelUserTotalCount", granularity: "None", start, end, breakdown: ["FunnelStep"], filter }),
      ]);
      if (!completion.length) {
        // Not under that name: say which funnels there are.
        const names = await api.dimensionValues({ metric: "FunnelUserTotalCount", dimensions: ["FunnelName"], start, end });
        const list = names.flatMap((d) => d.values ?? []).map((v) => v.displayValue ?? v.value);
        throw new Error(`no funnel "${name}" in the last ${days} days. Funnels: ${list.join(", ") || "none yet"} (--funnel <name>)`);
      }
      const count = Object.fromEntries(users.map((s) => [s.breakdowns?.[0]?.value, mean(s.dataPoints)]));
      const rows = completion
        .map((s) => [s.breakdowns?.[0]?.displayValue ?? s.breakdowns?.[0]?.value, count[s.breakdowns?.[0]?.value], mean(s.dataPoints)])
        .sort((a, b) => String(a[0]).localeCompare(String(b[0]), undefined, { numeric: true }));
      const worst = rows.reduce((w, r) => (r[2] != null && (!w || r[2] < w[2]) ? r : w), null);
      console.log(table(["Step", "Players", "Completed"], rows.map((r) => [r[0], format(r[1], "count"), format(r[2], "pct")])));
      if (worst) console.log(`\nBiggest drop: ${worst[0]} (${format(worst[2], "pct")} complete it). Fix that step first.`);
    } else if (f.platforms) {
      for (const [metric, unit] of [["ForwardD1Retention", "pct"], ["AveragePlayTimeMinutesPerDAU", "num"], ["ClientFpsP10", "num"]]) {
        console.log(`\n${metric}`);
        out(await api.query({ metric, granularity: "OneDay", start, end, breakdown: ["Platform"] }), unit);
      }
    } else if (f.economy) {
      out(await api.query({ metric: "EconomyTransactionAmount", granularity: "None", start, end, breakdown: ["FlowType", "TransactionType"] }), "count");
    } else if (f.metric) {
      const filter = f.filter
        ? [{ dimension: String(f.filter).split("=")[0], values: String(f.filter).split("=")[1].split(","), operation: "In" }]
        : undefined;
      out(await api.query({ metric: f.metric, granularity: f.granularity ?? "OneDay", start, end, breakdown: f.breakdown ? String(f.breakdown).split(",") : undefined, filter }));
    } else {
      const { md, file } = await scorecard(api, game, days);
      console.log(md);
      console.log(`  ${file}`);
    }
  } catch (e) {
    console.error(e.message);
    process.exitCode = 1;
  }
}
