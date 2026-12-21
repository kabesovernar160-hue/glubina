// Draws the instrument atlas for the driver's console (1024x1024, sprites at 2x).
// Usage: node build.mjs <resvgModuleDir> <outPng>
// Cells are listed in SPRITES; keep them in sync with src/shared/Config/Instruments.luau.
import { writeFileSync } from "node:fs";
import { createRequire } from "node:module";
import path from "node:path";

const [resvgDir, outPng] = process.argv.slice(2);
const { Resvg } = createRequire(path.join(resvgDir, "index.js"))(resvgDir);

const rad = (deg) => (deg * Math.PI) / 180;
// Point on a circle, angle 0 = up, clockwise.
const at = (c, r, deg) => [c + r * Math.sin(rad(deg)), c - r * Math.cos(rad(deg))];
const f = (n) => n.toFixed(2);

const defs = `
<linearGradient id="brass" x1="0" y1="0" x2="1" y2="1">
	<stop offset="0" stop-color="#f3d68f"/><stop offset=".28" stop-color="#b98a3e"/>
	<stop offset=".5" stop-color="#e3bd6c"/><stop offset=".75" stop-color="#7d5a24"/><stop offset="1" stop-color="#b48743"/>
</linearGradient>
<linearGradient id="brassIn" x1="0" y1="0" x2="1" y2="1">
	<stop offset="0" stop-color="#5b4018"/><stop offset="1" stop-color="#d9b060"/>
</linearGradient>
<radialGradient id="face" cx=".45" cy=".38" r=".75">
	<stop offset="0" stop-color="#f4ead0"/><stop offset=".7" stop-color="#e6d8b4"/><stop offset="1" stop-color="#b9a679"/>
</radialGradient>
<radialGradient id="hub" cx=".36" cy=".3" r=".8">
	<stop offset="0" stop-color="#fbe6ad"/><stop offset=".45" stop-color="#c2923f"/><stop offset="1" stop-color="#6a4a1b"/>
</radialGradient>
<radialGradient id="cap" cx=".42" cy=".3" r=".85">
	<stop offset="0" stop-color="#fbf3dd"/><stop offset=".55" stop-color="#e3d5b0"/><stop offset="1" stop-color="#a08d63"/>
</radialGradient>
<radialGradient id="capDown" cx=".5" cy=".62" r=".8">
	<stop offset="0" stop-color="#f2a24a"/><stop offset=".6" stop-color="#d9772a"/><stop offset="1" stop-color="#7c3a10"/>
</radialGradient>
<linearGradient id="steel" x1="0" y1="0" x2="0" y2="1">
	<stop offset="0" stop-color="#59666a"/><stop offset=".5" stop-color="#2d373b"/><stop offset="1" stop-color="#171d20"/>
</linearGradient>
<linearGradient id="rim" x1="0" y1="0" x2="1" y2="1">
	<stop offset="0" stop-color="#7d4a2c"/><stop offset=".45" stop-color="#4a2716"/><stop offset="1" stop-color="#22100a"/>
</linearGradient>
<linearGradient id="chrome" x1="0" y1="0" x2="1" y2="0">
	<stop offset="0" stop-color="#6d777a"/><stop offset=".35" stop-color="#e8eeee"/><stop offset=".6" stop-color="#98a2a4"/><stop offset="1" stop-color="#3c4548"/>
</linearGradient>
<linearGradient id="gloss" x1=".2" y1="0" x2=".5" y2="1">
	<stop offset="0" stop-color="#fff" stop-opacity=".42"/><stop offset=".5" stop-color="#fff" stop-opacity=".05"/><stop offset="1" stop-color="#fff" stop-opacity="0"/>
</linearGradient>
<radialGradient id="knob" cx=".36" cy=".3" r=".8">
	<stop offset="0" stop-color="#ff9a78"/><stop offset=".4" stop-color="#c8412b"/><stop offset="1" stop-color="#571409"/>
</radialGradient>
<radialGradient id="lampOn" cx=".5" cy=".45" r=".6">
	<stop offset="0" stop-color="#fffbe2"/><stop offset=".45" stop-color="#ffd066"/><stop offset="1" stop-color="#e07c16"/>
</radialGradient>
<radialGradient id="lampOff" cx=".4" cy=".35" r=".7">
	<stop offset="0" stop-color="#8f6a3a"/><stop offset="1" stop-color="#2c1c0c"/>
</radialGradient>
<filter id="shadow" x="-30%" y="-30%" width="160%" height="160%"><feDropShadow dx="0" dy="5" stdDeviation="5" flood-color="#000" flood-opacity=".6"/></filter>
<filter id="soft" x="-30%" y="-30%" width="160%" height="160%"><feDropShadow dx="0" dy="2" stdDeviation="2" flood-color="#000" flood-opacity=".6"/></filter>
<filter id="blur" x="-40%" y="-40%" width="180%" height="180%"><feGaussianBlur stdDeviation="6"/></filter>
`;

function sector(c, r0, r1, a0, a1, attrs) {
	const [x0, y0] = at(c, r1, a0), [x1, y1] = at(c, r1, a1), [x2, y2] = at(c, r0, a1), [x3, y3] = at(c, r0, a0);
	return `<path d="M${f(x0)} ${f(y0)}A${r1} ${r1} 0 0 1 ${f(x1)} ${f(y1)}L${f(x2)} ${f(y2)}A${r0} ${r0} 0 0 0 ${f(x3)} ${f(y3)}Z" ${attrs}/>`;
}
function screw(x, y, r, turn) {
	const dx = r * 0.72 * Math.cos(rad(turn)), dy = r * 0.72 * Math.sin(rad(turn));
	return `<circle cx="${x}" cy="${y + 1.5}" r="${r + 1.5}" fill="#000" opacity=".45"/><circle cx="${x}" cy="${y}" r="${r}" fill="url(#hub)"/>
	<path d="M${f(x - dx)} ${f(y - dy)}L${f(x + dx)} ${f(y + dy)}" stroke="#3b270c" stroke-width="${r * 0.32}" stroke-linecap="round"/>`;
}
// Round instrument body: shadow, brass bezel, dark inner step, cream enamel face.
function bezel(c, r, width) {
	return `<circle cx="${c}" cy="${c}" r="${r}" fill="url(#brass)" filter="url(#shadow)"/>
	<circle cx="${c}" cy="${c}" r="${r - 1}" fill="none" stroke="#fff0c0" stroke-opacity=".55" stroke-width="1.6"/>
	<circle cx="${c}" cy="${c}" r="${r - width * 0.55}" fill="none" stroke="#4a3210" stroke-opacity=".5" stroke-width="1.5"/>
	<circle cx="${c}" cy="${c}" r="${r - width + 5}" fill="url(#brassIn)"/>
	<circle cx="${c}" cy="${c}" r="${r - width}" fill="url(#face)"/>`;
}
// Dark shade that the bezel casts on the face.
function faceShade(c, r) {
	return `<circle cx="${c}" cy="${c}" r="${r - 3}" fill="none" stroke="#2b1c08" stroke-opacity=".5" stroke-width="7" filter="url(#blur)"/>`;
}
function recess(x, y, w, h) {
	return `<rect x="${x - 4}" y="${y - 4}" width="${w + 8}" height="${h + 8}" rx="9" fill="url(#brass)"/>
	<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="6" fill="#14191b"/>
	<rect x="${x}" y="${y}" width="${w}" height="${h * 0.4}" rx="6" fill="#000" opacity=".5"/>`;
}

function wheel(s) {
	const c = s / 2;
	let out = `<circle cx="${c}" cy="${c}" r="160" fill="none" stroke="#000" stroke-width="34" opacity=".45" filter="url(#blur)" transform="translate(0 7)"/>`;
	for (const a of [0, 120, 240]) {
		out += `<g transform="rotate(${a} ${c} ${c})"><path d="M${c - 13} ${c - 30}L${c - 9} ${c - 152}H${c + 9}L${c + 13} ${c - 30}Z" fill="url(#chrome)" stroke="#20282a" stroke-width="2"/>
		<circle cx="${c}" cy="${c - 76}" r="4.5" fill="#20282a"/><circle cx="${c}" cy="${c - 104}" r="3.6" fill="#20282a"/></g>`;
	}
	out += `<circle cx="${c}" cy="${c}" r="160" fill="none" stroke="#160a05" stroke-width="35"/>
	<circle cx="${c}" cy="${c}" r="160" fill="none" stroke="url(#rim)" stroke-width="31"/>
	<circle cx="${c - 1.5}" cy="${c - 2.5}" r="165" fill="none" stroke="#e0a47a" stroke-opacity=".35" stroke-width="5"/>`;
	for (let i = 0; i < 18; i++) {
		const a = i * 20 + 10;
		if (Math.min(a % 120, 120 - (a % 120)) < 15) continue;
		const [x0, y0] = at(c, 146.5, a), [x1, y1] = at(c, 173, a);
		out += `<path d="M${f(x0)} ${f(y0)}L${f(x1)} ${f(y1)}" stroke="#1a0c06" stroke-opacity=".75" stroke-width="3"/>`;
	}
	for (const a of [0, 120, 240]) {
		out += `<g transform="rotate(${a} ${c} ${c})"><path d="M${c - 25} ${c - 176}Q${c} ${c - 182} ${c + 25} ${c - 176}L${c + 21} ${c - 143}Q${c} ${c - 148} ${c - 21} ${c - 143}Z" fill="url(#brass)" stroke="#3d2809" stroke-width="1.5"/></g>`;
	}
	// King spoke: orange mark that shows how far the wheel is turned.
	out += `<path d="M${c - 7} ${c - 178}H${c + 7}L${c + 6} ${c - 146}H${c - 6}Z" fill="#e2702a"/>`;
	out += `<circle cx="${c}" cy="${c}" r="42" fill="url(#brass)" filter="url(#soft)"/><circle cx="${c}" cy="${c}" r="33" fill="url(#steel)"/><circle cx="${c}" cy="${c}" r="21" fill="url(#hub)"/>`;
	for (let i = 0; i < 6; i++) { const [x, y] = at(c, 37.5, i * 60 + 30); out += `<circle cx="${f(x)}" cy="${f(y)}" r="2.6" fill="#4a3210"/>`; }
	return out;
}

function telegraph(s) {
	const c = s / 2, R = 198;
	let out = bezel(c, R, 32);
	const fills = ["#cbbd96", "#dccfa9", "#bf4a30", "#f2e8cc", "#f8f0da"]; // astern full .. ahead full
	fills.forEach((fill, i) => { out += sector(c, 62, 163, -120 + i * 48, -72 + i * 48, `fill="${fill}" stroke="#2a2118" stroke-width="2.4"`); });
	for (let a = -120; a <= 120; a += 12) {
		if ((a + 120) % 48 === 0) continue;
		const [x0, y0] = at(c, 163, a), [x1, y1] = at(c, 154, a);
		out += `<path d="M${f(x0)} ${f(y0)}L${f(x1)} ${f(y1)}" stroke="#2a2118" stroke-opacity=".6" stroke-width="2"/>`;
	}
	out += faceShade(c, 166);
	out += recess(c - 58, c + 86, 116, 48);
	for (let i = 0; i < 8; i++) { const [x, y] = at(c, 183, i * 45 + 22.5); out += screw(+f(x), +f(y), 6, i * 37); }
	return out;
}

function gauge(s) {
	const c = s / 2, R = 150;
	let out = bezel(c, R, 24);
	for (let i = 0; i < 50; i++) {
		const major = i % 5 === 0, a = i * 7.2;
		const [x0, y0] = at(c, 121, a), [x1, y1] = at(c, major ? 104 : 112, a);
		out += `<path d="M${f(x0)} ${f(y0)}L${f(x1)} ${f(y1)}" stroke="#1d2326" stroke-width="${major ? 4 : 1.8}"/>`;
	}
	out += `<circle cx="${c}" cy="${c}" r="121" fill="none" stroke="#1d2326" stroke-width="1.8"/>`;
	out += faceShade(c, 126);
	out += recess(c - 46, c + 22, 92, 42);
	return out;
}

function plate(s) {
	return `<rect x="8" y="6" width="${s - 16}" height="${s - 16}" rx="22" fill="#10181a" filter="url(#shadow)"/>
	<rect x="8" y="6" width="${s - 16}" height="${s - 16}" rx="22" fill="#2b393b"/>
	<rect x="9.5" y="7.5" width="${s - 19}" height="${s - 19}" rx="20.5" fill="none" stroke="#8fa09e" stroke-opacity=".5" stroke-width="2.4"/>
	<rect x="14" y="12" width="${s - 28}" height="${s - 28}" rx="17" fill="none" stroke="#0c1112" stroke-opacity=".6" stroke-width="2"/>
	${screw(33, 31, 8, 25)}${screw(s - 33, 31, 8, 100)}${screw(33, s - 35, 8, 70)}${screw(s - 33, s - 35, 8, 150)}`;
}

function frame(w, h) {
	const hole = (o, r) => `M${o + r} ${o}H${w - o - r}A${r} ${r} 0 0 1 ${w - o} ${o + r}V${h - o - r}A${r} ${r} 0 0 1 ${w - o - r} ${h - o}H${o + r}A${r} ${r} 0 0 1 ${o} ${h - o - r}V${o + r}A${r} ${r} 0 0 1 ${o + r} ${o}Z`;
	return `<path fill-rule="evenodd" d="${hole(6, 18)}${hole(22, 7)}" fill="url(#brass)" filter="url(#soft)"/>
	<path d="${hole(7.5, 17)}" fill="none" stroke="#fff0c0" stroke-opacity=".6" stroke-width="1.6"/>
	<path d="${hole(22, 7)}" fill="none" stroke="#3a2608" stroke-width="3"/>`;
}

function cap(s, down) {
	const c = s / 2;
	return `<circle cx="${c}" cy="${c}" r="66" fill="url(#steel)" filter="url(#soft)"/>
	<circle cx="${c}" cy="${c}" r="61" fill="url(#brass)"/><circle cx="${c}" cy="${c}" r="54" fill="#120d06"/>
	<circle cx="${c}" cy="${c + (down ? 2 : 0)}" r="${down ? 48.5 : 51}" fill="url(#${down ? "capDown" : "cap"})"/>
	${down ? "" : `<ellipse cx="${c}" cy="${c - 23}" rx="35" ry="19" fill="url(#gloss)"/>`}
	<circle cx="${c}" cy="${c + (down ? 2 : 0)}" r="${down ? 47 : 49.5}" fill="none" stroke="#fff" stroke-opacity="${down ? 0.14 : 0.5}" stroke-width="1.6"/>`;
}

function toggle(w, h, on) {
	const c = w / 2, m = h / 2;
	const y = on ? -1 : 1;
	return `<rect x="8" y="6" width="${w - 16}" height="${h - 14}" rx="14" fill="url(#brass)" filter="url(#soft)"/>
	<rect x="13" y="11" width="${w - 26}" height="${h - 24}" rx="10" fill="#222c2e"/>
	<circle cx="${c}" cy="${m - 2}" r="29" fill="url(#steel)"/><circle cx="${c}" cy="${m - 2}" r="24" fill="url(#brass)"/><circle cx="${c}" cy="${m - 2}" r="16" fill="#0b0f10"/>
	<path d="M${c - 8} ${m - 2}L${c - 12} ${m - 2 + y * 52}H${c + 12}L${c + 8} ${m - 2}Z" fill="url(#chrome)" stroke="#22292b" stroke-width="1.5"/>
	<circle cx="${c}" cy="${m - 2 + y * 55}" r="15" fill="url(#chrome)" stroke="#22292b" stroke-width="1.5"/>
	${screw(26, 24, 5, 30)}${screw(w - 26, h - 26, 5, 80)}`;
}

function lamp(s, on) {
	const c = s / 2;
	return `${on ? `<circle cx="${c}" cy="${c}" r="25" fill="#ffb040" opacity=".55" filter="url(#blur)"/>` : ""}
	<circle cx="${c}" cy="${c}" r="20" fill="url(#brass)"/><circle cx="${c}" cy="${c}" r="15.5" fill="url(#${on ? "lampOn" : "lampOff"})"/>
	<ellipse cx="${c - 3}" cy="${c - 6}" rx="7" ry="4" fill="#fff" opacity="${on ? 0.8 : 0.3}"/>`;
}

function needle(w, h) {
	const c = w / 2, p = h - 50; // pivot
	return `<g filter="url(#soft)"><path d="M${c} 6L${c + 6} ${p - 30}L${c + 8} ${p + 34}H${c - 8}L${c - 6} ${p - 30}Z" fill="#c23a24"/><path d="M${c} 6L${c - 6} ${p - 30}L${c - 8} ${p + 34}H${c}Z" fill="#e8694a"/>
	<circle cx="${c}" cy="${p}" r="14" fill="url(#hub)"/><circle cx="${c}" cy="${p}" r="4" fill="#3b270c"/></g>`;
}

// Telegraph handle, upright: hub, pointer and the red grip that rides on the bezel.
function handle(w, h) {
	const c = w / 2, p = h - 60;
	return `<g filter="url(#soft)"><path d="M${c} ${p - 78}L${c + 15} ${p - 44}H${c - 15}Z" fill="#e2702a" stroke="#3d1a06" stroke-width="2"/><circle cx="${c}" cy="${p}" r="50" fill="url(#brass)"/><circle cx="${c}" cy="${p}" r="38" fill="url(#steel)"/><circle cx="${c}" cy="${p}" r="25" fill="url(#hub)"/></g>`;
}
function grip(s) {
	const c = s / 2;
	return `<g filter="url(#soft)"><circle cx="${c}" cy="${c}" r="25" fill="url(#brass)"/><circle cx="${c}" cy="${c}" r="20" fill="url(#knob)"/><ellipse cx="${c - 5}" cy="${c - 7}" rx="7" ry="4.5" fill="#fff" opacity=".55"/></g>`;
}
// Warm light over the selected telegraph sector (48 degrees, pointing up).
function glow(w, h) {
	const c = w / 2, cy = 170;
	const p = (r, a) => `${f(c + r * Math.sin(rad(a)))} ${f(cy - r * Math.cos(rad(a)))}`;
	return `<path d="M${p(162, -23.4)}A162 162 0 0 1 ${p(162, 23.4)}L${p(64, 23.4)}A64 64 0 0 0 ${p(64, -23.4)}Z" fill="#ff9d2e" fill-opacity=".42" stroke="#ff8a1c" stroke-width="5"/>`;
}
function glass(s) {
	const c = s / 2, r = s / 2 - 4;
	return `<path d="M${c - r * 0.86} ${c - r * 0.1}A${r * 0.87} ${r * 0.87} 0 0 1 ${c + r * 0.72} ${c - r * 0.5}Q${c} ${c - r * 0.62} ${c - r * 0.86} ${c - r * 0.1}Z" fill="url(#gloss)"/>`;
}

export const SPRITES = {
	Wheel: [0, 0, 400, 400, () => wheel(400)],
	Telegraph: [400, 0, 420, 420, () => telegraph(420)],
	Cap: [824, 0, 144, 144, () => cap(144, false)],
	CapDown: [824, 148, 144, 144, () => cap(144, true)],
	LampOn: [824, 296, 64, 64, () => lamp(64, true)],
	LampOff: [892, 296, 64, 64, () => lamp(64, false)],
	Grip: [960, 296, 64, 64, () => grip(64)],
	Gauge: [0, 424, 320, 320, () => gauge(320)],
	Plate: [324, 424, 200, 200, () => plate(200)],
	Frame: [528, 424, 200, 120, () => frame(200, 120)],
	Needle: [732, 424, 48, 180, () => needle(48, 180)],
	Handle: [784, 424, 120, 160, () => handle(120, 160)],
	ToggleOn: [908, 424, 112, 192, () => toggle(112, 192, true)],
	ToggleOff: [908, 620, 112, 192, () => toggle(112, 192, false)],
	SectorGlow: [528, 548, 144, 120, () => glow(144, 120)],
	Glass: [324, 628, 200, 200, () => glass(200)],
};

const body = Object.values(SPRITES).map(([x, y, w, h, draw]) => `<svg x="${x}" y="${y}" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}">${draw()}</svg>`).join("\n");
const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024"><defs>${defs}</defs>${body}</svg>`;
writeFileSync(outPng, new Resvg(svg, { fitTo: { mode: "original" }, background: "rgba(0,0,0,0)" }).render().asPng());
console.log("saved", outPng);
