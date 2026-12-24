// Images de la page Roblox, dessinées avec les icônes du jeu (src/shared/Dessins.luau) : node outils/images.js [début…]
// Badges, passes, boosts, packs, boosts de serveur et icône du jeu en 512 × 512, miniatures en 1920 × 1080, dans
// assets/roblox/. Les vues du jeu (assets/roblox/vues) sont des captures de Studio. Avec des débuts de noms, seulement ces
// images : node outils/images.js pack- server-. PLANCHE=<fichier.html> écrit aussi une page qui les montre ensemble.
// Il faut la commande luau, Edge (ou un autre Chromium : NAVIGATEUR=<programme>) et la police du jeu, prise dans Roblox
// Studio (ou ailleurs : POLICE=<fichier>).
const fs = require("fs");
const os = require("os");
const path = require("path");
const { execFileSync } = require("child_process");
const { pathToFileURL } = require("url");

const ROOT = path.join(__dirname, "..");
const OUT = path.join(ROOT, "assets", "roblox");
const BROWSER = process.env.NAVIGATEUR || "C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe";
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

// nom du fichier : icône, teinte, forme (médaillon rond pour un badge, carré arrondi pour un article, « server » pour un
// boost de serveur : cadre doré et ruban), texte du bas, petites icônes autour (ce qu'un pack contient)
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
	"pass-vehicle": ["🚲", "mint", "square", "+50%"],
	"pass-seeds": ["🌱", "go", "square", "×2"],
	"boost-production": ["⚡", "purple", "square", "×2"],
	"boost-xp": ["⭐", "pink", "square", "×2"],
	"pack-starter": ["🎁", "go", "square", null, ["🌱", "🚲", "⭐"]],
	"pack-farmer": ["🏠", "info", "square", null, ["🌱", "🚲", "⭐", "👷", "⚡"]],
	"pack-tycoon": ["👑", "sel", "square", null, ["🌱", "🚲", "⭐", "👷", "⚡", "💰"]],
	"server-party": ["🎉", "pink", "server", "×2"],
	"server-sales": ["💰", "go", "server", "×2"],
	"server-production": ["⚡", "purple", "server", "×2"],
	"server-xp": ["⭐", "info", "server", "×2"],
	"server-staff": ["👷", "orange", "server", "+50%"],
	"server-growth": ["🌾", "mint", "server", "×2"],
	"server-speed": ["💨", "red", "server", "+25%"],
	"server-rain": ["🌧️", "info", "server", "5 MIN"],
};

// Fredoka One, la police du jeu, prise dans l'installation de Studio
function studioFont() {
	const versions = path.join(process.env.LOCALAPPDATA, "Roblox", "Versions");
	return fs.readdirSync(versions).map((v) => path.join(versions, v, "content", "fonts", "FredokaOne-Regular.ttf")).find((p) => fs.existsSync(p));
}
const FONT = process.env.POLICE || studioFont();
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

function image([key, tone, form, label, around]) {
	const [light, main, dark] = TONES[tone];
	const plate = (inset, fill, extra = "") =>
		form === "round"
			? `<circle cx="256" cy="256" r="${256 - inset}" fill="${fill}" ${extra}/>`
			: `<rect x="${inset}" y="${inset}" width="${512 - 2 * inset}" height="${512 - 2 * inset}" rx="${Math.max(0, 96 - inset)}" fill="${fill}" ${extra}/>`;
	const rays = Array.from({ length: 12 }, (_, i) => {
		const a = (i * Math.PI) / 6, b = a + Math.PI / 12;
		return `<path d="M256 256L${256 + 400 * Math.cos(a)} ${256 + 400 * Math.sin(a)}L${256 + 400 * Math.cos(b)} ${256 + 400 * Math.sin(b)}Z" fill="#fff" opacity="0.13"/>`;
	}).join("");
	const words = (text, y, size, fill, edge) =>
		`<text x="256" y="${y}" text-anchor="middle" ${FAMILY} font-size="${size}" fill="${fill}" stroke="${edge}" stroke-width="${size * 0.2}" stroke-linejoin="round" paint-order="stroke">${text}</text>`;
	const server = form === "server";
	const size = around ? 236 : server ? 252 : label ? 300 : 316;
	const y = around ? 138 : server ? 122 : label ? 76 : 98;
	const frame = form === "round" ? plate(10, "#ffd766") + plate(26, dark) : server ? plate(10, "url(#or)") + plate(30, dark) : plate(10, "#fff8ea");
	const plaque = form === "round" ? 34 : server ? 36 : 22;
	// Ce que le pack contient, en couronne autour de son dessin
	const ring = (around || []).map((one, i) => {
		const a = -Math.PI / 2 + ((i + 0.5) * 2 * Math.PI) / around.length;
		const [cx, cy] = [256 + 172 * Math.cos(a), 256 + 172 * Math.sin(a)];
		return `<circle cx="${cx}" cy="${cy}" r="52" fill="#fff8ea" stroke="${dark}" stroke-width="9"/><g transform="translate(${cx - 37} ${cy - 37}) scale(0.74)">${icon(one)}</g>`;
	}).join("");
	const ribbon = `<path d="M96 34L416 34L416 104L256 122L96 104Z" fill="${dark}"/><path d="M106 30L406 30L406 92L256 110L106 92Z" fill="url(#or)"/>` + words("SERVER", 87, 62, "#fff", "#6b4500");
	return `<defs><radialGradient id="fond" cx="0.5" cy="0.4" r="0.7"><stop offset="0" stop-color="${light}"/><stop offset="1" stop-color="${main}"/></radialGradient>
		<linearGradient id="or" x1="0" x2="0" y1="0" y2="1"><stop offset="0" stop-color="#fff0ae"/><stop offset="0.5" stop-color="#ffc52b"/><stop offset="1" stop-color="#e08a12"/></linearGradient>
		<clipPath id="plaque">${plate(plaque, "#fff")}</clipPath></defs>
		${plate(0, dark)}${frame}
		<g clip-path="url(#plaque)"><rect width="512" height="512" fill="url(#fond)"/>${rays}</g>
		${ring}
		<g transform="translate(${256 - size / 2} ${y}) scale(${size / 100})">${icon(key)}</g>
		${server ? ribbon : ""}
		${label ? words(label, 458, server ? 104 : 118, "#fff", dark) : ""}`;
}

function shoot(name, width, height, svg) {
	const html = path.join(temp, `${name}.html`);
	const png = path.join(OUT, `${name}.png`);
	fs.writeFileSync(html, `<!DOCTYPE html><meta charset="utf-8"><style>@font-face{font-family:Fredoka;src:url("${pathToFileURL(FONT).href}")}</style><body style="margin:0;overflow:hidden;background:transparent"><svg xmlns="http://www.w3.org/2000/svg" width="${width}" height="${height}" viewBox="0 0 ${width} ${height}" style="display:block">${svg}</svg>`);
	// Sous Linux, dans un conteneur, Chromium ne démarre pas avec son bac à sable
	const container = process.platform === "linux" ? ["--no-sandbox"] : [];
	execFileSync(BROWSER, [...container, "--headless=new", "--disable-gpu", "--allow-file-access-from-files", "--hide-scrollbars", "--default-background-color=00000000", `--user-data-dir=${path.join(temp, "profil")}`,
		"--force-device-scale-factor=1", `--window-size=${width},${height}`, `--screenshot=${png}`, pathToFileURL(html).href], { stdio: "ignore" });
	console.log(path.relative(ROOT, png));
}

// Une vue du jeu : x, y, largeur, hauteur de la zone montrée, agrandie à toute l'image
const view = (file, [x, y, w, h], width, height) =>
	`<svg width="${width}" height="${height}" viewBox="${x} ${y} ${w} ${h}" preserveAspectRatio="xMidYMid slice" style="filter:saturate(1.12) contrast(1.04)"><image href="${pathToFileURL(path.join(OUT, "vues", file + ".jpg")).href}" width="1920" height="1055"/></svg>`;

const sticker = (key, x, y, size, angle = 0) => `<g transform="translate(${x} ${y}) rotate(${angle}) scale(${size / 100}) translate(-50 -50)">${icon(key)}</g>`;

const big = (text, x, y, size, turn = 0, fill = "url(#titre)", anchor = "middle") => `<g transform="translate(${x} ${y}) rotate(${turn})"><text y="${size*0.07}" text-anchor="${anchor}" ${FAMILY} font-size="${size}" fill="#2a130a" stroke="#2a130a" stroke-width="${size*0.27}" stroke-linejoin="round">${text}</text><text text-anchor="${anchor}" ${FAMILY} font-size="${size}" fill="${fill}" stroke="#3a1f12" stroke-width="${size*0.2}" stroke-linejoin="round" paint-order="stroke">${text}</text></g>`;
const wrap = (body) => `<svg width="1920" height="1080" viewBox="0 0 1920 1080"><defs><linearGradient id="titre" x1="0" x2="0" y1="0" y2="1"><stop offset="0" stop-color="#fffbe0"/><stop offset="0.45" stop-color="#ffe04a"/><stop offset="1" stop-color="#ff9d1c"/></linearGradient><linearGradient id="gris" x1="0" x2="0" y1="0" y2="1"><stop offset="0" stop-color="#ffffff"/><stop offset="1" stop-color="#b9c0c8"/></linearGradient></defs>${body}</svg>`;
const pic = (file, [x,y,w], filter="saturate(1.12) contrast(1.04)", extra="") => { const k=1920/w; return `<g ${extra}><image href="${pathToFileURL(path.join(OUT,"vues",file+".jpg")).href}" x="${-x*k}" y="${-y*k}" width="${1920*k}" height="${1055*k}" preserveAspectRatio="none" style="filter:${filter}"/></g>`; };

const VIEWS = {
	icone: [512, 512, () => view("vue-fermier", [490, 325, 730, 730], 512, 512) + sticker("🌾", 432, 418, 170, 12)],
	"miniature-1-avant-apres": [1920,1080,()=>wrap('<clipPath id="g"><path d="M0 0H1040L880 1080H0Z"/></clipPath>'+pic("vue-grange",[660,200,1260])+`<g clip-path="url(#g)">${pic("vue-ruine",[1010,330,1260],"saturate(0.45) brightness(0.82) contrast(1.08)")}</g>`+'<path d="M1040 -10L880 1090" stroke="#fff" stroke-width="18"/>'+big("BEFORE",455,190,170,-3,"url(#gris)")+big("AFTER",1480,190,190,-3)+'<g transform="translate(960 560)"><circle r="92" fill="#ffc52b" stroke="#3a1f12" stroke-width="16"/><path d="M-44 -20H6V-50L56 0L6 50V20H-44Z" fill="#fff" stroke="#3a1f12" stroke-width="10" stroke-linejoin="round"/></g>')],
	"miniature-2-ferme": [1920,1080,()=>wrap(pic("vue-salut",[0,0,1875])+big("BUILD YOUR",1290,190,170,-3)+big("DREAM FARM!",1290,360,170,-3))],
	"miniature-3-recolte": [1920,1080,()=>wrap(pic("vue-recolte",[130,88,1700])+big("GROW, SELL,",640,210,165,-3)+big("GET RICH!",640,385,185,-3))],
	"miniature-4-dirigeable": [1920,1080,()=>wrap(pic("vue-vol",[470,115,1450])+big("FLY YOUR",1500,190,150,-3)+big("AIRSHIP!",1500,345,150,-3))],
};

fs.mkdirSync(OUT, { recursive: true });
const starts = process.argv.slice(2);
const wanted = (name) => starts.length === 0 || starts.some((start) => name.startsWith(start));
for (const [name, [width, height, draw]] of Object.entries(VIEWS)) {
	if (wanted(name)) shoot(name, width, height, draw());
}
for (const [name, spec] of Object.entries(IMAGES)) {
	if (wanted(name)) shoot(name, 512, 512, image(spec));
}
if (process.env.PLANCHE) {
	const names = [...Object.keys(VIEWS), ...Object.keys(IMAGES)].filter(wanted);
	fs.writeFileSync(process.env.PLANCHE, `<body style="margin:0;background:#dfe6ee">${names.map((n) => `<img width="230" src="${pathToFileURL(path.join(OUT, n + ".png")).href}">`).join("")}`);
}
fs.rmSync(temp, { recursive: true, force: true, maxRetries: 3 });
