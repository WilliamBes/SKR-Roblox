// Images de la page Roblox, dessinées avec les icônes du jeu (src/shared/Dessins.luau) : node outils/images.js
// Badges, passes, boosts et icône du jeu en 512 × 512, miniatures en 1920 × 1080, dans assets/roblox/. Les vues du jeu
// (assets/roblox/vues) sont des captures de Studio. Il faut Edge, Roblox Studio (police) et la commande luau.
const fs = require("fs");
const os = require("os");
const path = require("path");
const { execFileSync } = require("child_process");
const { pathToFileURL } = require("url");

const ROOT = path.join(__dirname, "..");
const OUT = path.join(ROOT, "assets", "roblox");
const EDGE = "C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe";
const LINE = 4.5; // contour des icônes, comme shared/Icone

const TONES = {
	go: ["#a5ee7e", "#35a53a", "#14501d"],
	info: ["#9ad6ff", "#2b86dd", "#103c6e"],
	purple: ["#d0b8ff", "#8656e8", "#3a1f78"],
	orange: ["#ffd29a", "#ee7a1c", "#743204"],
	pink: ["#ffc1e1", "#e2559a", "#6b1745"],
	sel: ["#fff0ae", "#ffc52b", "#6b4500"],
	mint: ["#aaf0e4", "#1fa994", "#0a4a42"],
	red: ["#ffb5ae", "#e04444", "#6b1420"],
};

// nom du fichier : icône, teinte, forme (médaillon rond pour un badge, carré arrondi pour un article)
const IMAGES = {
	"badge-firstSale": ["💰", "go", "round"],
	"badge-coop": ["🥚", "info", "round"],
	"badge-farmer": ["👷", "orange", "round"],
	"badge-mill": ["🥣", "mint", "round"],
	"badge-bakery": ["🍞", "red", "round"],
	"badge-legendary": ["⭐", "purple", "round"],
	"badge-harvest": ["🌾", "go", "round"],
	"badge-streak": ["🎁", "sel", "round"],
	"pass-sales": ["💰", "sel", "square", "×2"],
	"pass-staff": ["👷", "info", "square", "+50%"],
	"pass-vehicle": ["🚲", "mint", "square", "+30%"],
	"pass-seeds": ["🌱", "go", "square", "×2"],
	"boost-production": ["⚡", "purple", "square", "×2"],
	"boost-xp": ["⭐", "pink", "square", "×2"],
};

// Fredoka One, la police du jeu, prise dans l'installation de Studio
const VERSIONS = path.join(process.env.LOCALAPPDATA, "Roblox", "Versions");
const FONT = fs.readdirSync(VERSIONS).map((v) => path.join(VERSIONS, v, "content", "fonts", "FredokaOne-Regular.ttf")).find((p) => fs.existsSync(p));
const FAMILY = "font-family=\"Fredoka, 'Arial Black', sans-serif\"";

const temp = fs.mkdtempSync(path.join(os.tmpdir(), "images-"));

function load() {
	const script = path.join(ROOT, "tests", ".export-dessins.luau");
	fs.writeFileSync(script, `local D = require("../src/shared/Dessins")
local function json(v)
	if type(v) == "table" then
		local parts = {}
		if #v > 0 then
			for _, x in v do table.insert(parts, json(x)) end
			return "[" .. table.concat(parts, ",") .. "]"
		end
		for k, x in v do table.insert(parts, string.format("%q", k) .. ":" .. json(x)) end
		return "{" .. table.concat(parts, ",") .. "}"
	end
	return if type(v) == "string" then '"' .. v .. '"' else tostring(v)
end
print(json({ colors = D.colors, icons = D.icons }))`);
	try {
		return JSON.parse(execFileSync("luau", ["tests/.export-dessins.luau"], { cwd: ROOT, encoding: "utf8", maxBuffer: 1e8 }));
	} finally {
		fs.rmSync(script);
	}
}

const { colors, icons } = load();
const mix = (a, b, t) => a.map((v, i) => Math.round(v + (b[i] - v) * t));
const css = (c) => `rgb(${c.join(",")})`;
let gradients = 0;

// Une icône en SVG, sur sa grille de 100 : même contour et même relief que shared/Icone
function icon(key) {
	const defs = [];
	const body = [];
	for (const layer of icons[key]) {
		const shapes = layer.filter((s) => Array.isArray(s));
		let top = 100, bottom = 0;
		for (const [, y, w, h, , , angle = 0] of shapes) {
			const r = (angle * Math.PI) / 180;
			const half = (Math.abs(Math.sin(r)) * w + Math.abs(Math.cos(r)) * h) / 2;
			top = Math.min(top, y - half);
			bottom = Math.max(bottom, y + half);
		}
		const rect = ([x, y, w, h, , round, angle = 0], grow, fill) => {
			const rx = Math.min(w, h) * Math.min(round, 0.5) + (round > 0 ? grow : grow * 0.6);
			return `<rect x="${x - w / 2 - grow}" y="${y - h / 2 - grow}" width="${w + 2 * grow}" height="${h + 2 * grow}" rx="${rx}" transform="rotate(${angle} ${x} ${y})" fill="${fill}"/>`;
		};
		if (layer[0] !== "flat") {
			for (const s of shapes) body.push(rect(s, LINE, css(colors.dark)));
		}
		for (const s of shapes) {
			const color = colors[s[4]];
			if (s[4] === "dark") {
				body.push(rect(s, 0, css(color)));
				continue;
			}
			const id = `g${gradients++}`;
			defs.push(`<linearGradient id="${id}" gradientUnits="userSpaceOnUse" x1="0" x2="0" y1="${top}" y2="${bottom}" gradientTransform="rotate(${-(s[6] || 0)} ${s[0]} ${s[1]})">
				<stop offset="0" stop-color="${css(mix(color, [255, 255, 255], 0.3))}"/><stop offset="0.5" stop-color="${css(color)}"/><stop offset="1" stop-color="${css(mix(color, colors.dark, 0.25))}"/></linearGradient>`);
			body.push(rect(s, 0, `url(#${id})`));
		}
	}
	return `<defs>${defs.join("")}</defs>${body.join("")}`;
}

function image([key, tone, form, label]) {
	const [light, main, dark] = TONES[tone];
	const plate = (inset, fill, extra = "") =>
		form === "round"
			? `<circle cx="256" cy="256" r="${256 - inset}" fill="${fill}" ${extra}/>`
			: `<rect x="${inset}" y="${inset}" width="${512 - 2 * inset}" height="${512 - 2 * inset}" rx="${Math.max(0, 96 - inset)}" fill="${fill}" ${extra}/>`;
	const rays = Array.from({ length: 12 }, (_, i) => {
		const a = (i * Math.PI) / 6, b = a + Math.PI / 12;
		return `<path d="M256 256L${256 + 400 * Math.cos(a)} ${256 + 400 * Math.sin(a)}L${256 + 400 * Math.cos(b)} ${256 + 400 * Math.sin(b)}Z" fill="#fff" opacity="0.13"/>`;
	}).join("");
	const size = label ? 300 : 316;
	const y = label ? 76 : 98;
	return `<defs><radialGradient id="fond" cx="0.5" cy="0.4" r="0.7"><stop offset="0" stop-color="${light}"/><stop offset="1" stop-color="${main}"/></radialGradient>
		<clipPath id="plaque">${plate(form === "round" ? 34 : 22, "#fff")}</clipPath></defs>
		${plate(0, dark)}${form === "round" ? plate(10, "#ffd766") + plate(26, dark) : plate(10, "#fff8ea")}
		<g clip-path="url(#plaque)"><rect width="512" height="512" fill="url(#fond)"/>${rays}</g>
		<g transform="translate(${256 - size / 2} ${y}) scale(${size / 100})">${icon(key)}</g>
		${label ? `<text x="256" y="458" text-anchor="middle" ${FAMILY} font-size="118" fill="#fff" stroke="${dark}" stroke-width="24" stroke-linejoin="round" paint-order="stroke">${label}</text>` : ""}`;
}

function shoot(name, width, height, svg) {
	const html = path.join(temp, `${name}.html`);
	const png = path.join(OUT, `${name}.png`);
	fs.writeFileSync(html, `<!DOCTYPE html><meta charset="utf-8"><style>@font-face{font-family:Fredoka;src:url("${pathToFileURL(FONT).href}")}</style><body style="margin:0;overflow:hidden;background:transparent"><svg xmlns="http://www.w3.org/2000/svg" width="${width}" height="${height}" viewBox="0 0 ${width} ${height}" style="display:block">${svg}</svg>`);
	execFileSync(EDGE, ["--headless=new", "--disable-gpu", "--allow-file-access-from-files", "--hide-scrollbars", "--default-background-color=00000000", `--user-data-dir=${path.join(temp, "profil")}`,
		"--force-device-scale-factor=1", `--window-size=${width},${height}`, `--screenshot=${png}`, pathToFileURL(html).href], { stdio: "ignore" });
	console.log(path.relative(ROOT, png));
}

// Une vue du jeu : x, y, largeur, hauteur de la zone montrée, agrandie à toute l'image
const view = (file, [x, y, w, h], width, height) =>
	`<svg width="${width}" height="${height}" viewBox="${x} ${y} ${w} ${h}" preserveAspectRatio="xMidYMid slice" style="filter:saturate(1.12) contrast(1.04)"><image href="${pathToFileURL(path.join(OUT, "vues", file + ".jpg")).href}" width="1920" height="1055"/></svg>`;

const title = (text, y, size) =>
	`<text x="960" y="${y}" text-anchor="middle" ${FAMILY} font-size="${size}" fill="#fff" stroke="#3a1f12" stroke-width="${size * 0.24}" stroke-linejoin="round" paint-order="stroke">${text}</text>`;

const sticker = (key, x, y, size, angle = 0) => `<g transform="translate(${x} ${y}) rotate(${angle}) scale(${size / 100}) translate(-50 -50)">${icon(key)}</g>`;

const VIEWS = {
	icone: [512, 512, () => view("vue-fermier", [720, 325, 730, 730], 512, 512) + sticker("🌾", 88, 408, 190, -14)],
	"miniature-1-ferme": [1920, 1080, () => view("vue-ferme", [250, 250, 1465, 805], 1920, 1080) + title("BUILD YOUR DREAM FARM!", 190, 128)],
	"miniature-2-champ": [1920, 1080, () => view("vue-champ", [0, 0, 1920, 1055], 1920, 1080) + title("GROW & SELL!", 230, 170) + sticker("💰", 1240, 850, 330, 8)],
	"miniature-3-usine": [1920, 1080, () => view("vue-moulin", [0, 0, 1920, 1055], 1920, 1080) + title("HIRE. AUTOMATE. GET RICH!", 210, 118)],
};

fs.mkdirSync(OUT, { recursive: true });
for (const [name, [width, height, draw]] of Object.entries(VIEWS)) {
	shoot(name, width, height, draw());
}
for (const [name, spec] of Object.entries(IMAGES)) {
	shoot(name, 512, 512, image(spec));
}
// planche de contrôle : node outils/images.js <planche.html>
if (process.argv[2]) {
	fs.writeFileSync(process.argv[2], `<body style="margin:0;background:#dfe6ee">${[...Object.keys(VIEWS), ...Object.keys(IMAGES)].map((n) => `<img width="230" src="${pathToFileURL(path.join(OUT, n + ".png")).href}">`).join("")}`);
}
fs.rmSync(temp, { recursive: true, force: true, maxRetries: 3 });
