// Les icônes de l'interface, dessinées en relief : node outils/icones.js
// Une seule planche, assets/icones.png (1024 × 1024, 6 × 6 cases), à envoyer sur Roblox ; son numéro va dans
// src/client/Icone.luau, avec l'ordre des cases écrit par ce script dans src/client/Dessins/Planche.luau. Il faut Edge.
const fs = require("fs");
const os = require("os");
const path = require("path");
const { execFileSync } = require("child_process");
const { pathToFileURL } = require("url");

const ROOT = path.join(__dirname, "..");
const EDGE = "C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe";
const INK = "#2b1650";
const C = {
	white: "#ffffff", cream: "#fff1d8", gold: "#ffc928", amber: "#ff9417", red: "#ff4358", pink: "#ff6fb5", rose: "#ffb0d8",
	purple: "#9a5bff", lilac: "#d3b5ff", sky: "#36bdff", blue: "#2f7bff", ice: "#c5efff", green: "#3bd158", lime: "#a6ec3f",
	mint: "#3fe0bd", brown: "#c9793a", tan: "#f3c48d", grey: "#a9b2cc", steel: "#dfe6f5", night: "#3d3168", teal: "#14b8c4",
};

// Assombrit une couleur vers l'encre
const mix = (a, b, t) => "#" + [1, 3, 5].map((i) => Math.round(parseInt(a.slice(i, i + 2), 16) * (1 - t) + parseInt(b.slice(i, i + 2), 16) * t).toString(16).padStart(2, "0")).join("");

// Une forme gonflée, avec son propre contour. at : transformation, line : épaisseur du contour, filter : relief
function form(tag, color, { at = "", line = 3.4, relief = "puff" } = {}) {
	const c = C[color] || color;
	return `<g transform="${at}"><${tag} fill="${INK}" stroke="${INK}" stroke-width="${line * 2}" stroke-linejoin="round" stroke-linecap="round"/><g filter="url(#${relief})"><${tag} fill="${c}"/></g></g>`;
}
const P = (d, color, o) => form(`path d="${d}"`, color, o);
const B = (x, y, rx, ry, color, o) => form(`ellipse cx="${x}" cy="${y}" rx="${rx}" ry="${ry ?? rx}"`, color, o);
const R = (x, y, w, h, r, color, o) => form(`rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}"`, color, o);
// Détails sans contour
const dot = (x, y, rx, ry, color, turn = 0) => `<ellipse cx="${x}" cy="${y}" rx="${rx}" ry="${ry}" fill="${C[color] || color}" transform="rotate(${turn} ${x} ${y})"/>`;
const wire = (d, color, w) => `<path d="${d}" fill="none" stroke="${C[color] || color}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"/>`;
// Trait épais en relief, avec contour
const tube = (d, color, w, line = 3.4) => `${wire(d, INK, w + line * 2)}<g filter="url(#puff)">${wire(d, color, w)}</g>`;
const gloss = (x, y, rx, ry, turn = -30, o = 0.85) => `<ellipse cx="${x}" cy="${y}" rx="${rx}" ry="${ry}" fill="#fff" opacity="${o}" transform="rotate(${turn} ${x} ${y})"/>`;
const turn = (a, s, x = 50, y = 50) => `<g transform="rotate(${a} ${x} ${y})">${s}</g>`;
// Visage de jouet
const face = (x, y, s = 1, mouth = true) => [-1, 1].map((k) => dot(x + k * 9 * s, y, 3.6 * s, 4.8 * s, INK) + dot(x + k * 9 * s - 1.2 * s, y - 1.9 * s, 1.5 * s, 1.7 * s, "white") + dot(x + k * 15.5 * s, y + 6 * s, 3.4 * s, 2.2 * s, "#ff5f9e")).join("")
	+ (mouth ? wire(`M${x - 4 * s} ${y + 4.5 * s}q${4 * s} ${4.5 * s} ${8 * s} 0`, INK, 2.2 * s) : "");
const pt = (cx, cy, r, a) => [cx + r * Math.sin((a * Math.PI) / 180), cy - r * Math.cos((a * Math.PI) / 180)];
const poly = (list) => "M" + list.map((p) => p.map((v) => v.toFixed(2)).join(" ")).join("L") + "Z";
const starPath = (cx, cy, r, inner = 0.52, n = 5) => poly([...Array(n * 2)].map((_, i) => pt(cx, cy, i % 2 ? r * inner : r, (i * 180) / n)));
// Les pointes arrondies viennent d'un trait de la même couleur
const soft = (d, color, w) => `<path d="${d}" fill="${INK}" stroke="${INK}" stroke-width="${w + 6.8}" stroke-linejoin="round"/><g filter="url(#puff)"><path d="${d}" fill="${C[color] || color}" stroke="${C[color] || color}" stroke-width="${w}" stroke-linejoin="round"/></g>`;
const star = (x, y, r, color = "gold") => soft(starPath(x, y, r * 0.86), color, r * 0.28);
const HEART = "M50 84C20 64 12 48 14 34C16 18 38 12 50 30C62 12 84 18 86 34C88 48 80 64 50 84Z";
const DOLLAR = "M62 37C58 30 42 30 40 39C38 49 62 48 61 59C60 69 42 70 37 62M50 24V76";
const coin = (x, y, r) => `<g transform="translate(${x - r} ${y - r}) scale(${r / 50})">${B(50, 50, 50, 50, "amber", { line: 3.4 * 50 / r })}${B(50, 47, 40, 39, "gold", { line: 0 })}${wire("M62 37C58 30 42 30 40 39C38 49 62 48 61 59C60 69 42 70 37 62M50 24V76", "#c96a00", 12)}${wire(DOLLAR, "white", 7.5)}</g>`;

const ICONS = {
	cart: () => tube("M8 22H20L27 40", "purple", 6) + B(44, 30, 13, 13, "sky") + gloss(40, 25, 4, 2.6) + B(66, 27, 14, 14, "gold") + gloss(62, 21, 4, 2.6) + P("M22 38H92L84 68Q83 72 78 72H37Q32 72 31 68Z", "pink")
		+ [42, 57, 72].map((x) => wire(`M${x} 47V62`, "white", 5)).join("") + B(41, 85, 7.5, 7.5, "night") + dot(41, 85, 3, 3, "gold") + B(75, 85, 7.5, 7.5, "night") + dot(75, 85, 3, 3, "gold"),
	teddy: () => B(23, 25, 14, 14, "brown") + dot(23, 25, 7, 7, "rose") + B(77, 25, 14, 14, "brown") + dot(77, 25, 7, 7, "rose") + B(50, 54, 38, 35, "brown") + B(50, 66, 17, 13, "cream", { line: 0 }) + face(50, 48, 1.25, false) + dot(50, 60, 6, 4.4, INK) + dot(48.5, 58.6, 2, 1.2, "white") + wire("M44 70Q50 75 56 70", INK, 2.6) + gloss(30, 34, 7, 4),
	gift: () => R(15, 44, 70, 46, 8, "pink") + R(42, 44, 16, 46, 0, "gold", { line: 0 }) + R(9, 30, 82, 19, 7, "rose") + R(41, 30, 18, 19, 1, "gold", { line: 0 }) + P("M50 29C30 30 18 22 24 13C31 3 46 14 50 29Z", "gold") + P("M50 29C70 30 82 22 76 13C69 3 54 14 50 29Z", "gold") + B(50, 27, 7, 7, "amber") + gloss(18, 37, 5, 2, 0),
	letter: () => R(9, 22, 82, 58, 9, "white") + wire("M13 28L50 56L87 28", "lilac", 5) + wire("M13 75L36 53M87 75L64 53", "lilac", 4) + `<g transform="translate(27 26) scale(0.5)">${P(HEART, "red", { line: 6 })}${gloss(30, 34, 8, 5)}</g>`,
	gear: () => P(poly([...Array(32)].map((_, i) => pt(50, 50, [43, 43, 33, 33][i % 4], (i * 360) / 32 - 5.6))), "grey") + B(50, 50, 25, 25, "steel", { line: 0 }) + B(50, 50, 13, 13, "sky") + gloss(45, 44, 4, 2.6),
	trade: () => P("M14 26H56V12L90 34L56 56V42H14Q9 42 9 34Q9 26 14 26Z", "gold") + P("M86 58H44V44L10 66L44 88V74H86Q91 74 91 66Q91 58 86 58Z", "sky") + gloss(20, 31, 5, 2, 0) + gloss(50, 63, 6, 2, 0),
	power: () => R(41, 5, 18, 28, 5, "steel") + R(17, 24, 66, 30, 10, "red") + R(11, 47, 78, 13, 6, "gold") + [-1, 1].map((k) => dot(50 + k * 14, 39, 7, 7.5, "white") + dot(50 + k * 12, 41, 3.4, 3.9, INK) + wire(`M${50 + k * 23} 27L${50 + k * 8} 33`, INK, 4)).join("") + B(50, 78, 31, 11, "lime") + face(50, 76, 0.8) + wire("M12 68L6 63M88 68L94 63", "gold", 5),
	bolt: () => soft("M58 8L22 55H46L38 92L80 40H55L66 8Z", "gold", 4) + gloss(50, 26, 3, 11, 38),
	rebirth: () => tube("M23 63A30 30 0 0 1 66 25", "pink", 13) + tube("M77 37A30 30 0 0 1 34 75", "sky", 13) + soft("M62 10L84 32L56 40Z", "pink", 4) + soft("M38 90L16 68L44 60Z", "sky", 4) + star(50, 50, 15),
	robot: () => wire("M50 26V14", INK, 9) + wire("M50 26V14", "steel", 4) + B(50, 11, 6.5, 6.5, "red") + B(12, 56, 7, 11, "gold") + B(88, 56, 7, 11, "gold") + R(15, 26, 70, 60, 18, "sky") + R(24, 37, 52, 36, 12, "#1f1a45", { line: 0, relief: "flat" }) + dot(39, 52, 6, 8, "ice") + dot(61, 52, 6, 8, "ice") + wire("M42 65Q50 71 58 65", "ice", 3.4) + gloss(27, 32, 7, 2.6, -8),
	cash: () => turn(-10, R(10, 42, 74, 40, 6, "#1fa347") + R(12, 30, 74, 40, 6, "green") + dot(49, 50, 13, 13, "#c9f7c8") + wire("M54 45C52 42 45 42 45 46C45 50 54 49 54 54C54 58 46 58 44 55M49.5 40V60", "#178a3b", 3.4) + dot(22, 40, 4, 4, "#c9f7c8") + dot(76, 60, 4, 4, "#c9f7c8")) + coin(75, 72, 19),
	coins: () => P("M37 25L28 10Q40 14 50 8Q60 14 72 10L63 25Z", "amber") + P("M36 28C14 42 6 62 12 78C16 90 30 92 50 92C70 92 84 90 88 78C94 62 86 42 64 28Z", "amber") + R(31, 22, 38, 10, 5, "pink") + coin(50, 62, 19) + gloss(25, 54, 4, 9, 25),
	clover: () => tube("M52 56Q56 80 68 90", "#1b9b45", 6) + [0, 90, 180, 270].map((a) => turn(a + 45, `<g transform="translate(29 5) scale(0.42)">${P("M50 98C20 72 8 52 12 32C16 12 40 10 50 28C60 10 84 12 88 32C92 52 80 72 50 98Z", "green", { line: 8 })}</g>` + wire("M50 40V26", "lime", 3), 50, 46)).join("") + dot(50, 46, 4, 4, "lime"),
	crown: () => soft("M14 74L9 30L31 48L50 16L69 48L91 30L86 74Z", "gold", 4) + R(13, 68, 74, 18, 7, "amber") + B(9, 27, 6.5, 6.5, "pink") + B(50, 13, 7.5, 7.5, "sky") + B(91, 27, 6.5, 6.5, "pink") + B(50, 77, 6, 5, "red", { line: 1.5 }) + dot(29, 77, 4, 3.6, "sky") + dot(71, 77, 4, 3.6, "sky") + gloss(27, 58, 3, 8, 12),
	star: () => star(50, 53, 47) + face(50, 52, 1.2) + gloss(43, 27, 3, 7, 22),
	gem: () => soft("M28 18H72L92 42L50 90L8 42Z", "pink", 4) + `<path d="M28 18L36 42L50 90L8 42Z" fill="#fff" opacity="0.28"/><path d="M36 42H64L50 90Z" fill="#fff" opacity="0.14"/><path d="M64 42L72 18L92 42L50 90Z" fill="#8a1fb0" opacity="0.22"/><path d="M28 18L36 42L50 18L64 42L72 18Z" fill="#fff" opacity="0.38"/>` + wire("M8 42H92", "#ffd9ef", 2) + gloss(27, 31, 6, 3, -50),
	up: () => R(8, 8, 84, 84, 22, "amber") + soft("M50 21L78 51H62V77H38V51H22Z", "white", 5),
	party: () => turn(45, P("M50 96L27 40H73Z", "purple") + `<path d="M31 50H69L64.500 61H35.500ZM40 72H60L55.500 83H44.500Z" fill="${C.gold}"/>` + B(50, 40, 24, 9, "pink"), 44, 56) + tube("M62 34Q58 20 68 10", "sky", 5, 2.6) + tube("M70 42Q84 38 92 46", "lime", 5, 2.6) + star(82, 21, 12) + B(44, 14, 5, 5, "red", { line: 2.6 }) + B(88, 64, 5, 5, "sky", { line: 2.6 }),
	moon: () => soft("M62 12A40 40 0 1 0 88 66A34 34 0 0 1 62 12Z", "gold", 4) + dot(35, 40, 5, 5, "#f0a312") + dot(30, 62, 3.4, 3.4, "#f0a312") + dot(50, 76, 4, 4, "#f0a312") + star(77, 29, 14, "white"),
	dice: () => turn(-10, R(12, 12, 76, 76, 19, "white") + [[31, 31], [69, 31], [50, 50], [31, 69], [69, 69]].map(([x, y]) => dot(x, y, 8, 8, "pink")).join("")),
	hand: () => R(28, 74, 46, 19, 7, "pink") + P("M40 52V16Q40 7 48 7Q56 7 56 16V40Q58 36 64 37Q70 38 70 43Q73 40 78 42Q83 44 83 50V62Q83 78 66 78H46Q38 78 33 71L18 54Q13 47 19 42Q25 38 31 44Z", "white") + wire("M57 44V52M70 47V54", "lilac", 3),
	lock: () => tube("M31 48V34A19 19 0 0 1 69 34V48", "steel", 9) + R(16, 43, 68, 48, 13, "gold") + dot(50, 62, 8, 8, INK) + wire("M50 64V76", INK, 7) + gloss(27, 51, 6, 2.6, -10),
	hammer: () => tube("M47 45L22 88", "brown", 11) + turn(-30, R(20, 14, 60, 32, 8, "sky") + R(11, 9, 18, 42, 7, "red") + R(71, 9, 18, 42, 7, "red") + gloss(50, 21, 12, 3, 0), 50, 34),
	question: () => R(8, 8, 84, 84, 22, "purple") + tube("M35 38Q36 23 51 23Q67 24 66 38Q65 47 55 51Q50 53 50 61", "white", 11, 1) + B(50, 77, 7, 7, "white", { line: 1 }),
	friends: () => P("M46 92Q44 58 69 58Q94 58 93 92Z", "pink") + B(69, 37, 20, 20, "tan") + face(69, 38, 0.8) + P("M7 94Q6 62 32 62Q58 62 57 94Z", "sky") + B(32, 42, 21, 21, "tan") + face(32, 43, 0.85),
	trophy: () => tube("M26 24H12Q10 46 30 50M74 24H88Q90 46 70 50", "amber", 7) + R(43, 58, 14, 18, 2, "amber") + R(27, 74, 46, 17, 6, "purple") + P("M22 12H78Q80 62 50 64Q20 62 22 12Z", "gold") + star(50, 35, 14, "white") + gloss(31, 28, 3, 9, 4),
	capsule: () => turn(-18, P("M20 54H80Q84 92 50 93Q16 92 20 54Z", "mint") + P("M20 50Q14 7 50 7Q86 7 80 50Z", "#e6f4ff") + star(50, 31, 15, "pink") + R(14, 45, 72, 11, 5, "purple") + gloss(31, 25, 3.5, 9, 20) + face(50, 71, 0.95)),
	pet: () => B(19, 42, 10, 13, "purple") + B(39, 23, 11, 14, "purple") + B(62, 23, 11, 14, "purple") + B(82, 42, 10, 13, "purple") + P("M50 44C68 44 82 62 78 77C74 92 60 86 50 86C40 86 26 92 22 77C18 62 32 44 50 44Z", "purple") + dot(50, 70, 15, 11, "rose") + dot(39, 22, 5, 7, "rose") + dot(62, 22, 5, 7, "rose") + dot(19, 42, 4.500, 6.500, "rose") + dot(82, 42, 4.500, 6.500, "rose"),
	aura: () => `<circle cx="50" cy="50" r="38" fill="${C.ice}" opacity="0.5"/>` + tube("M50 10A40 40 0 1 1 49.900 10Z", "sky", 7) + P("M27 80Q28 58 50 58Q72 58 73 80Q50 94 27 80Z", "purple") + B(50, 44, 18, 18, "tan") + face(50, 45, 0.75) + star(50, 11, 12) + star(87, 62, 10, "pink") + star(13, 62, 10, "lime"),
	dollar: () => coin(50, 50, 43) + gloss(27, 26, 4, 9, 42),
	family1: () => B(50, 52, 42, 39, "tan") + P("M50 15C74 15 90 32 90 50C90 60 82 58 78 66C74 74 66 68 58 74C50 80 44 72 36 76C28 80 24 68 18 64C10 60 10 52 10 48C12 28 28 15 50 15Z", "pink", { line: 0 }) + B(50, 47, 11, 9, "#8a3f78", { line: 1, relief: "flat" }) + [[26, 36, 30, "gold"], [40, 24, -20, "white"], [64, 26, 40, "sky"], [77, 42, 80, "lime"], [70, 62, 10, "gold"]].map(([x, y, a, c]) => turn(a, wire(`M${x - 3} ${y}h6`, c, 4.500), x, y)).join("") + face(47, 64, 0.9),
	family2: () => B(27, 27, 15, 15, "green") + B(73, 27, 15, 15, "green") + B(50, 57, 42, 33, "green") + [27, 73].map((x) => dot(x, 27, 9.500, 9.500, "white") + dot(x, 28, 5.500, 6.500, INK) + dot(x - 2, 25, 2, 2.2, "white")).join("") + dot(20, 61, 6, 4, "pink") + dot(80, 61, 6, 4, "pink") + wire("M30 62Q50 78 70 62", INK, 4) + gloss(38, 40, 8, 3, -8),
	family3: () => wire("M50 24V13", INK, 9) + wire("M50 24V13", "steel", 4) + B(50, 10, 6, 6, "gold") + R(12, 23, 76, 66, 16, "sky") + R(22, 34, 56, 34, 9, "ice", { line: 0, relief: "flat" }) + face(50, 48, 1.1) + dot(32, 78, 5, 5, "red") + dot(47, 78, 5, 5, "gold") + wire("M60 78H74", INK, 5),
	family4: () => P("M14 88V48C14 22 30 9 50 9C70 9 86 22 86 48V88C86 94 78 92 74 86C70 80 66 82 62 88C58 93 54 92 50 86C46 80 42 82 38 88C34 93 30 92 26 86C22 82 14 96 14 88Z", "lilac") + dot(37, 44, 6.500, 9, INK) + dot(63, 44, 6.500, 9, INK) + dot(35, 40, 2.4, 3, "white") + dot(61, 40, 2.4, 3, "white") + dot(50, 61, 7, 8, INK) + dot(50, 64, 4, 3.600, "pink") + dot(25, 56, 5, 3.4, "pink") + dot(75, 56, 5, 3.4, "pink"),
	family5: () => wire("M8 66Q50 88 92 36", INK, 0.01) + turn(-20, tube("M22 44C-4 52 0 66 50 66C100 66 104 52 78 44", "gold", 7) , 50, 50) + B(50, 48, 31, 31, "purple") + dot(37, 33, 6, 5, "lilac") + dot(66, 62, 5, 4, "lilac") + face(50, 47, 1.15) + turn(-20, `<g clip-path="url(#bas)">${tube("M22 44C-4 52 0 66 50 66C100 66 104 52 78 44", "gold", 7)}</g>`, 50, 50) + star(85, 15, 10, "white"),
};

const names = Object.keys(ICONS);
const SHEET = 1024, SIDE = 6, CELL = 170;
const DEFS = `<defs>
<filter id="puff" x="-20%" y="-20%" width="140%" height="140%" color-interpolation-filters="sRGB">
<feGaussianBlur in="SourceAlpha" stdDeviation="3.2" result="b"/>
<feDiffuseLighting in="b" surfaceScale="7" diffuseConstant="1.12" lighting-color="#fff" result="d"><feDistantLight azimuth="240" elevation="58"/></feDiffuseLighting>
<feComposite in="SourceGraphic" in2="d" operator="arithmetic" k1="0.82" k2="0.29" result="s"/>
<feSpecularLighting in="b" surfaceScale="6" specularConstant="0.7" specularExponent="24" lighting-color="#fff" result="h"><feDistantLight azimuth="240" elevation="52"/></feSpecularLighting>
<feComposite in="s" in2="h" operator="arithmetic" k2="1" k3="0.55" result="t"/><feComposite in="t" in2="SourceAlpha" operator="in"/></filter>
<filter id="flat"><feOffset/></filter><clipPath id="bas"><rect x="-20" y="55" width="140" height="60"/></clipPath></defs>`;

const temp = fs.mkdtempSync(path.join(os.tmpdir(), "icones-"));
function shoot(png, width, height, body) {
	const html = path.join(temp, "page.html");
	fs.writeFileSync(html, `<!DOCTYPE html><meta charset="utf-8"><body style="margin:0;overflow:hidden;background:transparent"><svg xmlns="http://www.w3.org/2000/svg" width="${width}" height="${height}" style="display:block">${DEFS}${body}</svg>`);
	execFileSync(EDGE, ["--headless=new", "--disable-gpu", "--allow-file-access-from-files", "--hide-scrollbars", "--default-background-color=00000000", `--user-data-dir=${path.join(temp, "profil")}`, "--force-device-scale-factor=1", `--window-size=${width},${height}`, `--screenshot=${png}`, pathToFileURL(html).href], { stdio: "ignore" });
}
const place = (name, x, y, size) => `<g transform="translate(${x} ${y}) scale(${size / 112}) translate(6 6)">${ICONS[name]()}</g>`;

if (require.main === module) {
	fs.mkdirSync(path.join(ROOT, "assets"), { recursive: true });
	shoot(path.join(ROOT, "assets", "icones.png"), SHEET, SHEET, names.map((n, i) => place(n, (i % SIDE) * CELL, Math.floor(i / SIDE) * CELL, CELL)).join(""));
	fs.writeFileSync(path.join(ROOT, "src", "client", "Dessins", "Planche.luau"), `-- Écrit par outils/icones.js, ne pas modifier : les cases de la planche d'icônes, de gauche à droite puis de haut en bas.\nreturn { side = ${SIDE}, cell = ${CELL}, names = { ${names.map((n) => `"${n}"`).join(", ")} } }\n`);
	// planche de contrôle : node outils/icones.js <image.png>
	if (process.argv[2]) {
		const tones = ["#ff62ad", "#38a5ff", "#ff9a2c", "#43cf4f", "#a162ff", "#f4f0ff"];
		shoot(path.resolve(process.argv[2]), 1680, 1160, `<rect width="1680" height="1160" fill="#cfe6ff"/>` + names.map((n, i) => {
			const x = 20 + (i % 7) * 236, y = 20 + Math.floor(i / 7) * 226;
			return `<rect x="${x}" y="${y + 6}" width="216" height="206" rx="34" fill="#00000030"/><rect x="${x}" y="${y}" width="216" height="206" rx="34" fill="${tones[(i + Math.floor(i / 7)) % 6]}"/>${place(n, x + 18, y + 13, 180)}`;
		}).join(""));
	}
}
fs.rmSync(temp, { recursive: true, force: true, maxRetries: 3 });
module.exports = { ICONS, DEFS };
