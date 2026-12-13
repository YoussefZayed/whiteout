#!/usr/bin/env node
// Exercise the exported loader without a display. This checks the player
// download path, not the graphics driver or the rest of the engine.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { runInNewContext } from "node:vm";

const site = new URL("../../build/site/", import.meta.url);
const raw = new URL("../../build/web/", import.meta.url);
const html = readFileSync(new URL("index.html", site), "utf8");
const code = html.slice(html.lastIndexOf("<script>") + 8, html.lastIndexOf("</script>"));
assert(code.includes("engine.startGame"), "Missing export loader");

async function check(search, expected, exercise = "") {
  const errors = [];
  const downloads = new Map();
  let first = "";
  const waits = [];
  const retry = {hidden: true};
  const status = {};
  let hidden = false;
  let focused = false;
  let completed = false;
  const elements = {
    canvas: {focus() { focused = true; }},
    veil: {remove() { hidden = true; }},
    retry, status, fill: {style: {}},
  };
  async function fetchPart(name, options) {
    if (completed && name === "index.wasm") return "restored";
    assert.match(name, /^[a-f0-9]{24}\.bin$/);
    first ||= name;
    const count = downloads.get(name) ?? 0;
    assert.equal(options.cache, count ? "reload" : "force-cache");
    if (name !== first) assert.equal(count, 0, "Repeated a healthy part");
    downloads.set(name, count + 1);
    if (name === first) {
      if (exercise === "late" && count < 4) return new Response(null, {status: 404});
      if (exercise === "gone") return new Response(null, {status: 404});
      if (exercise === "denied") return new Response(null, {status: 403});
      if (exercise === "network" && count === 0) throw new TypeError("Dropped connection");
    }
    const bytes = readFileSync(new URL(name, site));
    const short = name === first && (exercise === "short" || (exercise === "recover" && !count));
    return new Response(short ? bytes.subarray(1) : bytes);
  }
  const window = {fetch: fetchPart, DecompressionStream};
  class Engine {
    static getMissingFeatures() { return []; }
    constructor(config) {
      this.config = config;
      assert.deepEqual([...config.args], expected);
    }
    async startGame({canvas}) {
      assert.equal(canvas, elements.canvas);
      if (!exercise) return;
      for (const name of ["index.wasm", "index.pck"]) {
        const response = await window.fetch(name);
        const data = Buffer.from(await response.arrayBuffer());
        const wasm = name.endsWith(".wasm");
        assert.equal(response.headers.get("content-type"), wasm ? "application/wasm" : "application/octet-stream");
        assert.equal(data.length, this.config.fileSizes[name]);
        assert(data.equals(readFileSync(new URL(name, raw))), name + " changed during packing");
        if (wasm) await WebAssembly.compile(data);
      }
    }
  }
  await runInNewContext(code, {
    window, Engine, location: {protocol: "https:", search},
    console: {error: err => errors.push(err)},
    setTimeout: (resolve, ms) => { waits.push(ms); resolve(); },
    document: {getElementById: id => elements[id]},
    URLSearchParams, Blob, DecompressionStream, Response, Uint8Array,
  });
  const delay = [500, 1000, 2000, 4000, 8000];
  const retries = {late: 4, gone: 5, short: 1, network: 1, recover: 1}[exercise] ?? 0;
  assert.deepEqual(waits, delay.slice(0, retries));
  if (exercise) assert.equal(downloads.get(first), retries + 1);
  if (["short", "gone", "denied"].includes(exercise)) {
    assert.equal(errors.length, 1);
    assert.match(status.textContent, {short: /Incomplete download/, gone: /404/, denied: /403/}[exercise]);
    assert.equal(retry.hidden, false);
    assert(!hidden && !focused);
  } else {
    if (errors.length) throw errors[0];
    assert(hidden && focused && retry.hidden);
  }
  completed = true;
  assert.equal(await window.fetch("index.wasm"), "restored");
}

await check("", [], "all");
await check("?quality=performance&fps", ["--", "quality=performance", "fps"]);
await check("?quality=ultra", ["--", "quality=ultra"]);
await check("?quality=invalid&fps", ["--", "fps"]);
for (const test of ["late", "recover", "network", "short", "gone", "denied"]) await check("", [], test);
console.log("Verified WebAssembly, game bytes, launch arguments, selective retries and download errors.");
