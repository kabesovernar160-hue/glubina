// Draws the cabin decor sheet (1024x1024): sea chart, posters, blueprint, gauge faces, name plates.
// Used by SurfaceGuis in Workspace.Submarine.Interior. All drawings are original.
// Usage: node decor.mjs <resvgModuleDir> <outPng>
import { writeFileSync } from "node:fs";
import { createRequire } from "node:module";
import path from "node:path";

const [resvgDir, outPng] = process.argv.slice(2);
const { Resvg } = createRequire(path.join(resvgDir, "index.js"))(resvgDir);
const FONT = "Bahnschrift, Arial Narrow, Arial";
const rad = (d) => (d * Math.PI) / 180;
const text = (x, y, size, fill, value, extra = "") =>
	`<text x="${x}" y="${y}" font-family="${FONT}" font-weight="700" font-size="${size}" fill="${fill}" text-anchor="middle" ${extra}>${value}</text>`;

// Closed wavy contour around a center.
function contour(cx, cy, rx, ry, seed, attrs) {
	const n = 40, p = [];
	for (let i = 0; i < n; i++) {
		const a = (i / n) * Math.PI * 2;
		const k = 1 + 0.13 * Math.sin(a * 3 + seed) + 0.07 * Math.sin(a * 5 + seed * 2.3) + 0.04 * Math.sin(a * 9 + seed);
		p.push([cx + Math.cos(a) * rx * k, cy + Math.sin(a) * ry * k]);
	}
	let d = "";
	for (let i = 0; i < n; i++) {
		const [x, y] = p[i], [nx, ny] = p[(i + 1) % n];
		d += `${i ? "Q" : `M${(p[n - 1][0] + x) / 2} ${(p[n - 1][1] + y) / 2}Q`}${x.toFixed(1)} ${y.toFixed(1)} ${((x + nx) / 2).toFixed(1)} ${((y + ny) / 2).toFixed(1)}`;
	}
	return `<path d="${d}Z" ${attrs}/>`;
}

function stains(w, h, n, seed) {
	let o = "";
	for (let i = 0; i < n; i++) {
		const r = (k) => Math.abs(Math.sin(seed * 12.9 + i * 78.2 + k * 37.7) * 43758.5) % 1;
		o += `<ellipse cx="${r(1) * w}" cy="${r(2) * h}" rx="${10 + r(3) * 60}" ry="${8 + r(4) * 40}" fill="#6b4a20" opacity="${0.03 + r(5) * 0.05}"/>`;
	}
	return o;
}

function chart(w, h) {
	let o = `<rect width="${w}" height="${h}" fill="#d9cba3"/>`;
	const blues = ["#c3c3a4", "#a9b8a4", "#8fa9a0", "#74959a", "#587d8c", "#3d6175", "#27465b"];
	blues.forEach((c, i) => { o += contour(410 + i * 6, 250 + i * 4, 285 - i * 40, 205 - i * 29, 1.3 + i * 0.25, `fill="${c}" stroke="#2c3b3f" stroke-opacity=".55" stroke-width="1.4"`); });
	for (let x = 40; x < w; x += 80) o += `<path d="M${x} 14V${h - 14}" stroke="#4d3b1f" stroke-opacity=".28"/>`;
	for (let y = 40; y < h; y += 80) o += `<path d="M14 ${y}H${w - 14}" stroke="#4d3b1f" stroke-opacity=".28"/>`;
	o += contour(92, 96, 62, 54, 4, `fill="#b99a5f" stroke="#3b2a12" stroke-width="2"`) + text(92, 100, 15, "#3b2a12", "ПОРТ");
	[[250, 130, 40], [330, 110, 90], [545, 160, 200], [250, 330, 480], [575, 330, 700], [350, 195, 1000], [505, 380, 350], [360, 330, 1200], [500, 212, 2800]].forEach(([x, y, v]) => { o += text(x, y, 13, "#22313a", v); });
	o += `<path d="M130 130C190 190 210 210 270 205S350 260 420 262" fill="none" stroke="#a5321e" stroke-width="3.5" stroke-dasharray="11 7"/>`;
	o += `<path d="M432 254l18 18m0-18l-18 18" stroke="#e2b04a" stroke-width="5"/>` + text(442, 300, 22, "#f0dca6", "ОТРАДА") + text(442, 320, 14, "#f0dca6", "6000 м");
	o += `<circle cx="442" cy="263" r="26" fill="none" stroke="#e2b04a" stroke-width="2"/>`;
	const c = [590, 88];
	o += `<circle cx="${c[0]}" cy="${c[1]}" r="46" fill="#d9cba3" stroke="#3b2a12" stroke-width="2"/><circle cx="${c[0]}" cy="${c[1]}" r="39" fill="none" stroke="#3b2a12"/>`;
	for (let i = 0; i < 8; i++) { const r = i % 2 ? 24 : 40; o += `<path transform="rotate(${i * 45} ${c[0]} ${c[1]})" d="M${c[0]} ${c[1] - r}L${c[0] + 6} ${c[1]}H${c[0] - 6}Z" fill="${i ? "#3b2a12" : "#a5321e"}"/>`; }
	o += `<rect x="24" y="${h - 84}" width="196" height="60" fill="#d9cba3" stroke="#3b2a12" stroke-width="2"/>` + text(122, h - 56, 21, "#3b2a12", "ГЛУБИНЫ, м") + text(122, h - 36, 13, "#3b2a12", "лист 4");
	o += stains(w, h, 14, 3) + `<rect x="12" y="12" width="${w - 24}" height="${h - 24}" fill="none" stroke="#3b2a12" stroke-width="3"/><path d="M${w / 3} 0V${h}M${(w * 2) / 3} 0V${h}M0 ${h / 2}H${w}" stroke="#5a4320" stroke-opacity=".22" stroke-width="3"/>`;
	o += `<circle cx="196" cy="392" r="30" fill="none" stroke="#5b3411" stroke-opacity=".35" stroke-width="6"/>`;
	return o;
}

// "Quiet on board": sound rings leave the boat, something listens below.
function quiet(w, h) {
	let o = `<rect width="${w}" height="${h}" fill="#1f3d42"/><rect y="${h * 0.55}" width="${w}" height="${h * 0.45}" fill="#142a30"/>`;
	for (let i = 1; i < 6; i++) o += `<circle cx="150" cy="150" r="${i * 31}" fill="none" stroke="#e0a04a" stroke-width="${7 - i}" stroke-opacity="${1 - i * 0.16}"/>`;
	o += `<ellipse cx="150" cy="150" rx="46" ry="19" fill="#d9772a"/><rect x="138" y="120" width="22" height="18" rx="4" fill="#d9772a"/><path d="M104 150l-14-13v26z" fill="#8c3a26"/><circle cx="176" cy="148" r="6" fill="#f3dfae"/><circle cx="156" cy="148" r="4" fill="#f3dfae"/>`;
	o += `<path d="M0 ${h}V330Q60 262 150 270T300 318V${h}Z" fill="#0a171b"/><ellipse cx="112" cy="318" rx="17" ry="8" fill="#e8d9ac"/><ellipse cx="190" cy="318" rx="17" ry="8" fill="#e8d9ac"/><circle cx="112" cy="317" r="5" fill="#0a171b"/><circle cx="190" cy="317" r="5" fill="#0a171b"/>`;
	o += text(150, 44, 40, "#efdfb4", "ТИШЕ!") + text(150, 372, 23, "#efdfb4", "ВНИЗУ СЛЫШНО") + text(150, 398, 23, "#efdfb4", "КАЖДЫЙ ШАГ");
	return o + stains(w, h, 8, 5) + `<rect x="7" y="7" width="${w - 14}" height="${h - 14}" fill="none" stroke="#efdfb4" stroke-width="3"/>`;
}

function seal(w, h) {
	let o = `<rect width="${w}" height="${h}" fill="#d9c79a"/><rect width="${w}" height="96" fill="#a03a26"/>`;
	o += text(150, 44, 29, "#f1e4be", "ПРОБОИНА?") + text(150, 78, 23, "#f1e4be", "ДЕЙСТВУЙ!");
	const step = (y, n, a, b) => `<circle cx="48" cy="${y}" r="25" fill="#24383c"/>${text(48, y + 10, 28, "#f1e4be", n)}<text x="88" y="${y - 3}" font-family="${FONT}" font-weight="700" font-size="21" fill="#24383c">${a}</text><text x="88" y="${y + 20}" font-family="${FONT}" font-size="17" fill="#24383c">${b}</text>`;
	o += step(142, 1, "ПЕРЕКРОЙ ВЕНТИЛЬ", "красное колесо") + step(212, 2, "ПРИЖМИ ЗАПЛАТУ", "ящик у шлюза") + step(282, 3, "ЗАТЯНИ БОЛТЫ", "крест-накрест");
	o += `<path d="M40 330H260" stroke="#24383c" stroke-width="3"/>` + text(150, 362, 19, "#a03a26", "НЕ БРОСАЙ ПОСТ") + text(150, 388, 19, "#a03a26", "БЕЗ ПРЕДУПРЕЖДЕНИЯ");
	return o + stains(w, h, 9, 8);
}

function blueprint(w, h) {
	let o = `<rect width="${w}" height="${h}" fill="#23485c"/>`;
	for (let x = 0; x < w; x += 19) o += `<path d="M${x} 0V${h}" stroke="#9cc4cf" stroke-opacity=".13"/>`;
	for (let y = 0; y < h; y += 19) o += `<path d="M0 ${y}H${w}" stroke="#9cc4cf" stroke-opacity=".13"/>`;
	const s = `fill="none" stroke="#dcebe6" stroke-width="2"`;
	o += `<path d="M44 140Q44 98 92 96H262Q322 100 344 140Q322 180 262 184H92Q44 182 44 140Z" ${s}/><path d="M92 96V184M262 96V184" ${s} stroke-dasharray="6 4"/><path d="M150 96L160 62H216L222 96M172 62V40M196 62V48" ${s}/><path d="M96 190H250Q262 200 250 208H96Q84 200 96 190Z" ${s}/><path d="M318 118L350 96V184L318 162" ${s}/>`;
	for (const x of [116, 150, 184, 218]) o += `<circle cx="${x}" cy="132" r="9" ${s}/>`;
	o += `<ellipse cx="358" cy="140" rx="5" ry="26" ${s}/><path d="M44 226H344M44 219V233M344 219V233" ${s}/>` + text(194, 246, 14, "#dcebe6", "42 м") + text(78, 30, 21, "#dcebe6", "ГЛУБИНА-4");
	return o + stains(w, h, 5, 2) + `<rect x="6" y="6" width="${w - 12}" height="${h - 12}" fill="none" stroke="#dcebe6" stroke-width="2"/>`;
}

// Gauge face without name and needle: DialController adds both. danger: angles of the red arc.
function dial(s, danger) {
	const c = s / 2, R = c - 1;
	let o = `<circle cx="${c}" cy="${c}" r="${R}" fill="#e4d6ae"/><circle cx="${c}" cy="${c}" r="${R - 5}" fill="none" stroke="#5a4320" stroke-opacity=".5" stroke-width="2"/>`;
	const at = (r, a) => `${(c + r * Math.sin(rad(a))).toFixed(1)} ${(c - r * Math.cos(rad(a))).toFixed(1)}`;
	if (danger) o += `<path d="M${at(R - 18, danger[0])}A${R - 18} ${R - 18} 0 0 1 ${at(R - 18, danger[1])}" fill="none" stroke="#b23a22" stroke-width="9"/>`;
	for (let i = 0; i <= 20; i++) { const a = -130 + i * 13; o += `<path d="M${at(R - 12, a)}L${at(R - (i % 5 ? 21 : 30), a)}" stroke="#1d2326" stroke-width="${i % 5 ? 2 : 4.5}"/>`; }
	return o;
}

function clock(s) {
	const c = s / 2, R = c - 1;
	let o = `<circle cx="${c}" cy="${c}" r="${R}" fill="#e4d6ae"/><circle cx="${c}" cy="${c}" r="${R - 5}" fill="none" stroke="#5a4320" stroke-opacity=".5" stroke-width="2"/>`;
	for (let i = 0; i < 60; i++) o += `<path transform="rotate(${i * 6} ${c} ${c})" d="M${c} ${c - R + 10}V${c - R + (i % 5 ? 15 : 21)}" stroke="#1d2326" stroke-width="${i % 5 ? 1.5 : 4}"/>`;
	for (let i = 1; i <= 12; i++) o += text((c + 48 * Math.sin(rad(i * 30))).toFixed(1), (c - 48 * Math.cos(rad(i * 30)) + 7).toFixed(1), 19, "#1d2326", i);
	return o;
}

function label(w, h, value) {
	return `<rect width="${w}" height="${h}" rx="8" fill="#8f6430"/><rect x="3" y="3" width="${w - 6}" height="${h - 6}" rx="6" fill="#e2d4ac"/><rect x="7" y="7" width="${w - 14}" height="${h - 14}" rx="4" fill="none" stroke="#24383c" stroke-width="2"/>
	<circle cx="17" cy="${h / 2}" r="4" fill="#8f6430"/><circle cx="${w - 17}" cy="${h / 2}" r="4" fill="#8f6430"/>${text(w / 2, h / 2 + (value.length > 10 ? 7.5 : 9.5), value.length > 10 ? 21 : 27, "#24383c", value)}`;
}

const sprites = [
	[0, 0, 680, 480, chart(680, 480)],
	[0, 484, 300, 420, quiet(300, 420)],
	[684, 0, 300, 420, seal(300, 420)],
	[304, 484, 380, 270, blueprint(380, 270)],
	// Cells of Config/Dials.Faces
	[688, 424, 164, 164, dial(164, [70, 130])],
	[856, 424, 164, 164, dial(164, [-130, -80])],
	[688, 592, 164, 164, dial(164)],
	[856, 592, 164, 164, clock(164)],
];
const plates = ["ВОДИТЕЛЬ", "АКУСТИК", "МЕХАНИК", "ИССЛЕДОВАТЕЛЬ", "ШЛЮЗ", "ДВИГАТЕЛЬ", "ФАРЫ", "СОНАР", "КИСЛОРОД", "БАТАРЕЯ 1", "БАТАРЕЯ 2", "БАТАРЕЯ 3"];
plates.forEach((name, i) => sprites.push([304 + (i % 3) * 240, 760 + Math.floor(i / 3) * 52, 236, 48, label(236, 48, name)]));

const body = sprites.map(([x, y, w, h, s]) => `<svg x="${x}" y="${y}" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}">${s}</svg>`).join("");
writeFileSync(outPng, new Resvg(`<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">${body}</svg>`, { background: "rgba(0,0,0,0)" }).render().asPng());
console.log("saved", outPng);
