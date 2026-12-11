#!/usr/bin/env node
// Starts a playtest, lets it run, optionally runs Luau checks in the Server or Client, takes a screenshot,
// stops, and prints the console. Fails (exit 1) on script errors in the output or a check that returns
// something starting with "FAIL". It refuses to touch a playtest it didn't start.
//   node tools/playtest.mjs [--seconds 8] [--tests games/<game>] [--server <check.luau>]... [--client <check.luau>]...
//                           [--shot] [--keep]
// --tests runs every check in the game's tests/ folder: *.server.luau in the Server, then *.client.luau in the
// Client, each in name order (so server checks that set up state, like coins, run first).
// A check is a Luau chunk that returns a string (e.g. "PASS stage=3" or "FAIL no coins").
// --keep leaves the playtest running afterwards (to look around or drive it with more tools).
import { readdirSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import { saveImages, withStudio } from "./studio.mjs";

const args = process.argv.slice(2);
const opt = (name, fallback) => {
  const i = args.indexOf(name);
  return i >= 0 ? args[i + 1] : fallback;
};
const all = (name) => args.flatMap((a, i) => (a === name ? [args[i + 1]] : []));
const suites = all("--tests").map((dir) => join(dir, "tests"));
const suite = (suffix) =>
  suites.flatMap((dir) => readdirSync(dir).filter((f) => f.endsWith(suffix)).sort().map((f) => join(dir, f)));
const seconds = Number(opt("--seconds", 8));
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

// Lines in the console that mean a script broke.
export const ERROR = /(Script '.*', Line \d+|Stack Begin|^\s*Error|\[Error\]|attempt to |is not a valid member|Infinite yield possible|Requested module experienced an error)/i;

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  await withStudio(async (studio) => {
    const before = await studio.call("get_studio_state");
    if (!/Current Studio Mode: Edit/.test(before)) {
      throw new Error(`A playtest is already running; stop it in Studio first.\n${before}`);
    }
    // Studio usually clears the output when play starts; the marker finds this run's lines when it doesn't.
    const marker = `[playtest] start ${Date.now()}`;
    await studio.luau(`print(${JSON.stringify(marker)})`, "Edit");
    try {
      await studio.luau(`workspace:SetAttribute("TestRun", "${Date.now().toString(36)}")`, "Edit"); // a test run: silent, and saves to a throwaway store
      await studio.call("start_stop_play", { is_start: true });
      let state = "";
      for (let i = 0; i < 60; i++) {
        await sleep(1000);
        state = await studio.call("get_studio_state");
        if (/Server/.test(state) && /Client/.test(state)) break;
      }
      if (!/Client/.test(state)) throw new Error(`Playtest didn't start:\n${state}`);
      console.log(`playtest running, waiting ${seconds}s`);
      await sleep(seconds * 1000);

      let failed = false;
      for (const [context, files] of [
        ["Server", [...suite(".server.luau"), ...all("--server")]],
        ["Client", [...suite(".client.luau"), ...all("--client")]],
      ]) {
        for (const file of files) {
          // A check that throws is a failure, not a crash: the run goes on and the playtest still stops.
          const result = (await studio.luau(readFileSync(file, "utf8"), context).catch((e) => `FAIL threw: ${e.message}`)).trim();
          console.log(`${context} ${file}: ${result}`);
          if (/^FAIL/.test(result)) failed = true;
        }
      }
      if (args.includes("--shot")) {
        const { images } = await studio.full("screen_capture", { capture_id: `play_${Date.now()}` });
        for (const path of saveImages(images, `playtest-${Date.now()}`)) console.log(`screenshot: ${path}`);
      }

      // Only the output this playtest added.
      const consoleAll = await studio.call("get_console_output");
      const at = consoleAll.lastIndexOf(marker);
      const fresh = at >= 0 ? consoleAll.slice(at + marker.length) : consoleAll;
      if (!args.includes("--keep")) {
        await studio.call("start_stop_play", { is_start: false });
        for (let i = 0; i < 20; i++) {
          await sleep(500);
          if (/Current Studio Mode: Edit/.test(await studio.call("get_studio_state"))) break;
        }
      }
      console.log("--- console ---");
      console.log(fresh.trim().split("\n").slice(-80).join("\n"));
      const errors = fresh.split("\n").filter((l) => ERROR.test(l));
      if (errors.length) {
        console.log(`--- ${errors.length} error line(s) ---\n${errors.join("\n")}`);
        failed = true;
      }
      if (failed) process.exitCode = 1;
      else console.log("--- clean ---");
    } finally {
      // Clear the test-run flag. A --keep run can't (the Edit place is locked during Play); build clears it.
      if (!args.includes("--keep")) await studio.luau(`workspace:SetAttribute("TestRun", nil)`, "Edit").catch(() => {});
    }
  });
}
