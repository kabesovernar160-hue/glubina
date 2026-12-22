// Builds the icon atlas: white Lucide icons (ISC), 4 columns of 128 px cells.
// Usage: node build.mjs <node_modules dir with lucide-static and @resvg/resvg-js>
// Writes atlas.png and atlas.json next to this file. Keep the cells in sync with
// src/shared/Config/Icons.luau; add new icons at the end so old cells do not move.
import { readFileSync, writeFileSync } from "node:fs";
import { createRequire } from "node:module";
import path from "node:path";
import { fileURLToPath } from "node:url";

const modules = path.resolve(process.argv[2]);
const here = path.dirname(fileURLToPath(import.meta.url));
const { Resvg } = createRequire(path.join(modules, "index.js"))("@resvg/resvg-js");

const CELL = 128;
const COLUMNS = 4;
const PAD = 12;
const ICONS = [
	["TurnLeft", "rotate-ccw"], ["TurnRight", "rotate-cw"], ["Rise", "chevrons-up"], ["Dive", "chevrons-down"],
	["LightsOn", "lightbulb"], ["LightsOff", "lightbulb-off"], ["View", "video"], ["Exit", "log-out"],
	["Compass", "compass"], ["Gauge", "gauge"], ["Stop", "anchor"], ["Wheel", "ship-wheel"],
	["Depth", "waves"], ["Battery", "battery-medium"], ["Alert", "triangle-alert"], ["Seat", "armchair"],
	["Sonar", "radar"], ["Oxygen", "wind"], ["Repair", "wrench"], ["Close", "x"],
	["Plus", "plus"], ["Minus", "minus"], ["Mark", "map-pin"], ["MarkOff", "map-pin-off"],
	["Water", "droplets"], ["Noise", "audio-lines"], ["Listen", "ear"], ["Clock", "clock"],
	["Hull", "shield"], ["Power", "zap"], ["Scan", "scan-eye"], ["Record", "cassette-tape"],
];

const rows = Math.ceil(ICONS.length / COLUMNS);
let body = "";
const map = {};
ICONS.forEach(([name, source], index) => {
	const x = (index % COLUMNS) * CELL;
	const y = Math.floor(index / COLUMNS) * CELL;
	const svg = readFileSync(path.join(modules, "lucide-static", "icons", `${source}.svg`), "utf8");
	const inner = svg.replace(/<!--[\s\S]*?-->/g, "").replace(/^[\s\S]*?<svg[^>]*>/, "").replace("</svg>", "");
	const scale = (CELL - PAD * 2) / 24;
	body += `<g transform="translate(${x + PAD} ${y + PAD}) scale(${scale})" fill="none" stroke="#fff" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">${inner}</g>`;
	map[name] = { x, y, size: CELL, source: `lucide:${source}` };
});
const width = COLUMNS * CELL;
const height = rows * CELL;
const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="${width}" height="${height}">${body}</svg>`;
writeFileSync(path.join(here, "atlas.png"), new Resvg(svg).render().asPng());
writeFileSync(path.join(here, "atlas.json"), JSON.stringify(map, null, 2) + "\n");
console.log(`${ICONS.length} icons, ${width}x${height}`);
