// Compose les miniatures « progression » (1920 x 1080) dans assets/miniatures/ : node outils/miniatures.js
// Chaque miniature est un SVG (recadrages des illustrations de assets/ + textes), rendu en PNG par Edge sans fenêtre.
// Les chiffres affichés doivent rester atteignables en jeu (voir Config) : Roblox refuse les miniatures trompeuses.
const fs = require("fs");
const os = require("os");
const path = require("path");
const { execFileSync } = require("child_process");
const { pathToFileURL } = require("url");

const ASSETS = path.join(__dirname, "..", "assets");
const OUT = path.join(ASSETS, "miniatures");
const EDGE = process.env.EDGE || "C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe";
const W = 1920;
const H = 1080;

let masks = 0;

// Recadre une illustration : [sx, sy, sw, sh] dans l'image source, affiché dans le rectangle [x, y, w, h].
// fade = [cx, cy, rx, ry] (en parts du rectangle) : fond les bords dans une ellipse.
function crop(file, [sx, sy, sw, sh], [x, y, w, h], style = "", fade) {
	const buffer = fs.readFileSync(path.join(ASSETS, file));
	const width = buffer.readUInt32BE(16);
	const height = buffer.readUInt32BE(20);
	const href = `data:image/png;base64,${buffer.toString("base64")}`;
	const picture = `<svg overflow="hidden" x="${x}" y="${y}" width="${w}" height="${h}" viewBox="${sx} ${sy} ${sw} ${sh}" preserveAspectRatio="xMidYMid slice" style="${style}"><image href="${href}" width="${width}" height="${height}"/></svg>`;
	if (!fade) return picture;
	const [cx, cy, rx, ry] = fade;
	const id = `mask${masks++}`;
	return `<mask id="${id}" maskUnits="userSpaceOnUse" x="${x}" y="${y}" width="${w}" height="${h}"><ellipse cx="${x + cx * w}" cy="${y + cy * h}" rx="${rx * w}" ry="${ry * h}" fill="url(#fade)"/></mask><g mask="url(#${id})">${picture}</g>`;
}

// Texte gras à double contour. fill : couleur ou nom d'un dégradé de DEFS
function text(label, x, y, size, fill, { anchor = "middle", angle = 0, maxWidth } = {}) {
	const paint = fill.startsWith("#") ? fill : `url(#${fill})`;
	// Arial Black fait environ 0,72 fois sa taille par caractère : on resserre le texte s'il déborde
	const fit = maxWidth && label.length * size * 0.72 > maxWidth ? ` textLength="${maxWidth}" lengthAdjust="spacingAndGlyphs"` : "";
	const common = `x="${x}" y="${y}" text-anchor="${anchor}" font-size="${size}" font-family="'Arial Black', sans-serif" font-weight="900" stroke-linejoin="round" paint-order="stroke"${fit}`;
	return `<g transform="rotate(${angle} ${x} ${y})">
		<text ${common} fill="#000" stroke="#000" stroke-width="${size * 0.26}" transform="translate(0 ${size * 0.08})">${label}</text>
		<text ${common} fill="${paint}" stroke="#000" stroke-width="${size * 0.2}">${label}</text>
	</g>`;
}

const gradient = (id, top, bottom) =>
	`<linearGradient id="${id}" x1="0" y1="0" x2="0" y2="1"><stop offset="0.2" stop-color="${top}"/><stop offset="0.9" stop-color="${bottom}"/></linearGradient>`;

const DEFS = `<defs>
	${gradient("green", "#b6ff3d", "#1fb600")}
	${gradient("gold", "#fff36a", "#ff9d00")}
	${gradient("pink", "#ff9cf4", "#d91ce0")}
	${gradient("white", "#ffffff", "#c9d2e8")}
	${gradient("red", "#ff8a8a", "#ff1030")}
	${gradient("cyan", "#b8f6ff", "#1ec3ff")}
	<radialGradient id="fade"><stop offset="0.74" stop-color="#fff"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></radialGradient>
	<linearGradient id="shade" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#000" stop-opacity="0.65"/><stop offset="1" stop-color="#000" stop-opacity="0"/></linearGradient>
	<linearGradient id="shadeUp" x1="0" y1="1" x2="0" y2="0"><stop offset="0" stop-color="#000" stop-opacity="0.7"/><stop offset="1" stop-color="#000" stop-opacity="0"/></linearGradient>
</defs>`;

// 1. Avant / après : revenus calculés avec Config (départ, puis rebirth 4 avec de bonnes améliorations)
const beforeAfter = () => `
	${crop("minia1.png", [505, 20, 604, 680], [0, 0, 960, H], "filter: saturate(0.45) brightness(0.8)")}
	${crop("3.png", [880, 340, 534, 601], [960, 0, 960, H], "filter: saturate(1.15)")}
	<rect width="${W}" height="320" fill="url(#shade)"/>
	<rect y="760" width="${W}" height="320" fill="url(#shadeUp)"/>
	<path d="M985 -20 L935 1100" stroke="#000" stroke-width="40"/>
	<path d="M985 -20 L935 1100" stroke="#fff" stroke-width="18"/>
	${text("DAY 1", 470, 190, 150, "white", { angle: -3 })}
	${text("REBIRTH 4", 1450, 190, 140, "red", { angle: 3, maxWidth: 850 })}
	<path d="M620 420 C 780 250, 1040 250, 1170 360 L1225 300 L1265 535 L1030 520 L1095 455 C 990 385, 830 385, 710 495 Z"
		fill="url(#red)" stroke="#fff" stroke-width="16" stroke-linejoin="round" style="filter: drop-shadow(0 14px 0 #000)"/>
	${text("$5/s", 470, 1000, 170, "gold")}
	${text("$3,452,193/s", 1445, 995, 118, "pink", { maxWidth: 900 })}
`;

// 2. Quatre mondes et leurs multiplicateurs (Config.Worlds)
const worlds = () => {
	const panels = [
		{ sx: 15, bg: "#1f8f2f", mult: "x1", name: "PLAINS", fill: "white" },
		{ sx: 425, bg: "#1273c4", mult: "x2", name: "FROST", fill: "cyan" },
		{ sx: 825, bg: "#b8370c", mult: "x3.5", name: "MAGMA", fill: "gold" },
		{ sx: 1245, bg: "#6a14b8", mult: "x6", name: "VOID", fill: "pink" },
	];
	return panels.map((p, i) => {
		const x = i * 480;
		return `
		<radialGradient id="bg${i}" cx="0.5" cy="0.55" r="0.75"><stop offset="0" stop-color="${p.bg}"/><stop offset="1" stop-color="#12052e"/></radialGradient>
		<rect x="${x}" width="480" height="${H}" fill="url(#bg${i})"/>
		${crop("2.png", [p.sx, 395, 405, 546], [x, 300, 480, 647], "", [0.5, 0.52, 0.58, 0.52])}
		${text(p.mult, x + 240, 250, 180, p.fill, { maxWidth: 420 })}
		${text(p.name, x + 240, 1030, 76, "white", { maxWidth: 420 })}`;
	}).join("") + [480, 960, 1440].map((x) => `<path d="M${x} 0 V${H}" stroke="#000" stroke-width="22"/><path d="M${x} 0 V${H}" stroke="#fff" stroke-width="8"/>`).join("");
};

// 3. Météore Mythic : 0,2 % de chance, vaut x150 (Config.Rarities)
const mythic = () => `
	<radialGradient id="sky" cx="0.5" cy="0.55" r="0.7"><stop offset="0" stop-color="#ff2b55"/><stop offset="0.45" stop-color="#7a0f6e"/><stop offset="1" stop-color="#10042a"/></radialGradient>
	<rect width="${W}" height="${H}" fill="url(#sky)"/>
	${Array.from({ length: 24 }, (_, i) => `<path d="M960 600 L${960 + 1500 * Math.cos((i * Math.PI) / 12)} ${600 + 1500 * Math.sin((i * Math.PI) / 12)} L${960 + 1500 * Math.cos((i * Math.PI) / 12 + 0.1)} ${600 + 1500 * Math.sin((i * Math.PI) / 12 + 0.1)} Z" fill="#fff" opacity="0.08"/>`).join("")}
	${crop("3.png", [20, 10, 400, 340], [460, 230, 1000, 850], "filter: hue-rotate(-38deg) saturate(1.5)", [0.52, 0.5, 0.5, 0.47])}
	${text("1 IN 500", 960, 230, 210, "gold")}
	${text("MYTHIC", 420, 960, 140, "red", { angle: -8 })}
	${text("x150 $", 1520, 960, 160, "green", { angle: 8 })}
`;

fs.mkdirSync(OUT, { recursive: true });
const temp = fs.mkdtempSync(path.join(os.tmpdir(), "miniatures-"));
for (const [name, draw] of Object.entries({ "avant-apres": beforeAfter, mondes: worlds, mythique: mythic })) {
	const html = path.join(temp, `${name}.html`);
	const png = path.join(OUT, `${name}.png`);
	fs.writeFileSync(html, `<!DOCTYPE html><body style="margin:0;overflow:hidden"><svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}" style="display:block">${DEFS}${draw()}</svg>`);
	execFileSync(EDGE, ["--headless=new", "--disable-gpu", "--hide-scrollbars", `--user-data-dir=${path.join(temp, "profil")}`,
		"--force-device-scale-factor=1", `--window-size=${W},${H}`, `--screenshot=${png}`, pathToFileURL(html).href], { stdio: "ignore" });
	console.log(png);
}
fs.rmSync(temp, { recursive: true, force: true, maxRetries: 3 });
