// Images de la page Roblox : node outils/images.js [planche.png]
// Icône, passes et achats en 512 × 512, miniatures en 1920 × 1080, dans assets/roblox/. Elles reprennent les icônes de
// l'interface (outils/icones.js) et des captures de Studio (assets/roblox/vues). Une même vue prise sur fond blanc puis
// sur fond noir donne un détourage exact. Il faut Edge et Roblox Studio (police).
const fs = require("fs");
const os = require("os");
const path = require("path");
const { execFileSync } = require("child_process");
const { pathToFileURL } = require("url");
const { ICONS, DEFS } = require("./icones.js");

const OUT = path.join(__dirname, "..", "assets", "roblox");
const EDGE = "C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe";
const INK = "#2b1650";
const VERSIONS = path.join(process.env.LOCALAPPDATA, "Roblox", "Versions");
const FONT = fs.readdirSync(VERSIONS).map((v) => path.join(VERSIONS, v, "content", "fonts", "LuckiestGuy-Regular.ttf")).find((p) => fs.existsSync(p));
const temp = fs.mkdtempSync(path.join(os.tmpdir(), "images-"));

const TONES = {
	go: ["#b6ff8a", "#35b53a", "#14601d"],
	info: ["#a6e0ff", "#2b8df0", "#103c7e"],
	purple: ["#dcc4ff", "#8a4ff0", "#3a1f88"],
	orange: ["#ffd79a", "#ff861c", "#843a04"],
	pink: ["#ffc4e6", "#f0489f", "#7b1750"],
	sel: ["#fff3a8", "#ffc21c", "#7b5000"],
	mint: ["#b2fff0", "#1fbfa4", "#0a5a4f"],
	red: ["#ffb5ae", "#f04444", "#7b1420"],
};

// nom du fichier : icône, teinte, texte
const ITEMS = {
	"pass-vip": ["crown", "sel", "VIP"],
	"pass-auto": ["robot", "info", "AUTO"],
	"pass-money": ["cash", "go", "x2"],
	"pass-luck": ["clover", "mint", "LUCK"],
	"pass-fast": ["bolt", "orange", "x2"],
	"pass-shelf": ["teddy", "purple", "+10"],
	"pass-pets": ["pet", "purple", "+2"],
	"achat-toy": ["star", "sel", "TODAY"],
	"achat-giant": ["gift", "pink", "GIANT"],
	"achat-rebirth": ["rebirth", "red", "NOW"],
	"achat-save": ["teddy", "go", "SAVE"],
	"achat-rolls3": ["capsule", "pink", "x3"],
	"achat-rolls10": ["capsule", "sel", "x10"],
	"achat-boost": ["clover", "mint", "x3"],
};

const url = (file) => pathToFileURL(path.join(OUT, "vues", file)).href;
const data = (file) => `data:image/jpeg;base64,${fs.readFileSync(path.join(OUT, "vues", file)).toString("base64")}`;

function edge(html, png, width, height) {
	const page = path.join(temp, "page.html");
	fs.writeFileSync(page, `<!DOCTYPE html><meta charset="utf-8"><style>@font-face{font-family:Titre;src:url("${pathToFileURL(FONT).href}")}body{margin:0;overflow:hidden;background:transparent}</style>${html}`);
	execFileSync(EDGE, ["--headless=new", "--disable-gpu", "--allow-file-access-from-files", "--hide-scrollbars", "--virtual-time-budget=8000", "--default-background-color=00000000", `--user-data-dir=${path.join(temp, "profil")}`,
		"--force-device-scale-factor=1", `--window-size=${width},${height}`, `--screenshot=${png}`, pathToFileURL(page).href], { stdio: "ignore" });
}

// Détourage : la part du fond visible à travers chaque point est l'écart entre les deux vues
function cutout(name) {
	const png = path.join(temp, `${name}.png`);
	edge(`<canvas id="c" width="1920" height="1055" style="display:block"></canvas><script>
const load = (src) => new Promise((ok) => { const i = new Image(); i.onload = () => ok(i); i.src = src; });
(async () => {
	const g = document.getElementById("c").getContext("2d");
	const read = async (src) => { g.drawImage(await load(src), 0, 0); return g.getImageData(0, 0, 1920, 1055); };
	const w = await read("${data(name + "-blanc.jpg")}"), b = await read("${data(name + "-noir.jpg")}");
	const W = [180, 203, 219], B = [3, 9, 12];
	for (let i = 0; i < w.data.length; i += 4) {
		let seen = 0;
		for (let k = 0; k < 3; k++) seen += (w.data[i + k] - b.data[i + k]) / (W[k] - B[k]) / 3;
		let a = 1 - Math.min(1, Math.max(0, seen));
		a = a < 0.07 ? 0 : a > 0.93 ? 1 : a;
		for (let k = 0; k < 3; k++) w.data[i + k] = a ? (b.data[i + k] - (1 - a) * B[k]) / a : 0;
		w.data[i + 3] = a * 255;
	}
	g.putImageData(w, 0, 0);
})();
</script>`, png, 1920, 1055);
	return pathToFileURL(png).href;
}

const shoot = (name, width, height, svg) => {
	edge(`<svg xmlns="http://www.w3.org/2000/svg" width="${width}" height="${height}" viewBox="0 0 ${width} ${height}" style="display:block">${DEFS}
<defs><filter id="vif" x="-5%" y="-5%" width="110%" height="110%" color-interpolation-filters="sRGB"><feColorMatrix type="saturate" values="1.18"/><feComponentTransfer><feFuncR type="linear" slope="1.2"/><feFuncG type="linear" slope="1.2"/><feFuncB type="linear" slope="1.16"/></feComponentTransfer></filter><filter id="contour" x="-10%" y="-10%" width="120%" height="120%"><feMorphology in="SourceAlpha" operator="dilate" radius="9" result="g"/><feFlood flood-color="${INK}"/><feComposite in2="g" operator="in" result="c"/><feMerge><feMergeNode in="c"/><feMergeNode in="SourceGraphic"/></feMerge></filter></defs>${svg}</svg>`, path.join(OUT, `${name}.png`), width, height);
	console.log(`${name}.png`);
};

const rays = (cx, cy, count, color, opacity) => Array.from({ length: count }, (_, i) => {
	const a = (i / count) * Math.PI * 2, b = a + Math.PI / count;
	return `<path d="M${cx} ${cy}L${cx + 2400 * Math.cos(a)} ${cy + 2400 * Math.sin(a)}L${cx + 2400 * Math.cos(b)} ${cy + 2400 * Math.sin(b)}Z" fill="${color}" opacity="${opacity}"/>`;
}).join("");
const fond = (id, light, main, cx, cy, w, h) => `<defs><radialGradient id="${id}" gradientUnits="userSpaceOnUse" cx="${cx}" cy="${cy}" r="${Math.max(w, h) * 0.75}"><stop offset="0" stop-color="${light}"/><stop offset="1" stop-color="${main}"/></radialGradient></defs><rect width="${w}" height="${h}" fill="url(#${id})"/>${rays(cx, cy, 14, "#fff", 0.22)}`;
const title = (text, x, y, size, color = "#fff", angle = 0) => `<g transform="translate(${x} ${y}) rotate(${angle})" font-family="Titre" font-size="${size}" text-anchor="middle" stroke-linejoin="round">
<text y="${size * 0.07}" fill="${INK}" stroke="${INK}" stroke-width="${size * 0.26}">${text}</text><text fill="${color}" stroke="${INK}" stroke-width="${size * 0.2}" paint-order="stroke">${text}</text></g>`;
// Une partie d'un détourage : zone x, y, largeur, hauteur de la vue, posée centrée en cx, cy à la largeur voulue
let clips = 0;
function piece(href, [x, y, w, h], cx, cy, width, angle = 0) {
	const s = width / w, id = `z${++clips}`;
	return `<g filter="url(#contour)"><g transform="translate(${cx} ${cy}) rotate(${angle}) scale(${s}) translate(${-x - w / 2} ${-y - h / 2})" filter="url(#vif)"><clipPath id="${id}"><rect x="${x}" y="${y}" width="${w}" height="${h}"/></clipPath><image href="${href}" width="1920" height="1055" clip-path="url(#${id})"/></g></g>`;
}
// Vue plein cadre. Les vues tirées du tournage font 1080 de haut, les captures de Studio 1055.
const view = (file, [x, y, w, h], height = 1055) => `<svg width="1920" height="1080" viewBox="${x} ${y} ${w} ${h}" preserveAspectRatio="xMidYMid slice" style="filter:saturate(1.1) contrast(1.03)"><image href="${url(file)}" width="1920" height="${height}"/></svg>`;
// Tache de pâte : un rond aux bords en gouttes
const splat = (cx, cy, r, color) => `<g fill="${color}" stroke="${INK}" stroke-width="${r * 0.07}" paint-order="stroke">${[0, 1].map((top) => `<g ${top ? 'stroke="none"' : ""}><circle cx="${cx}" cy="${cy}" r="${r * 0.72}"/>${Array.from({ length: 11 }, (_, i) => {
	const a = (i / 11) * Math.PI * 2 + 0.2, d = r * (0.74 + ((i * 7) % 5) * 0.08), q = r * (0.15 + ((i * 3) % 4) * 0.035);
	return `<path d="M${cx} ${cy}L${cx + d * Math.cos(a)} ${cy + d * Math.sin(a)}" stroke="${top ? color : INK}" stroke-width="${q * (top ? 1.1 : 1.5)}"/><circle cx="${cx + d * Math.cos(a)}" cy="${cy + d * Math.sin(a)}" r="${q}"/>`;
}).join("")}</g>`).join("")}</g>`;
const sticker = (name, x, y, size, angle = 0) => `<g transform="translate(${x} ${y}) rotate(${angle}) scale(${size / 100}) translate(-50 -50)">${ICONS[name]()}</g>`;

function item([icon, tone, text]) {
	const [light, main, dark] = TONES[tone];
	const plate = (m, r) => `<rect x="${m}" y="${m}" width="${512 - 2 * m}" height="${512 - 2 * m}" rx="${r}"`;
	return `<defs><clipPath id="cadre">${plate(26, 78)}/></clipPath></defs>${plate(0, 104)} fill="${dark}"/>${plate(12, 92)} fill="#fff"/>
<g clip-path="url(#cadre)">${fond("f", light, main, 256, 210, 512, 512)}</g>${sticker(icon, 256, 206, 330)}${title(text, 256, 462, text.length > 4 ? 104 : 124)}`;
}

fs.mkdirSync(OUT, { recursive: true });
const presse = cutout("presse"), jouets = cutout("jouets"), crepes = cutout("crepes");
const PAGE = {
	icone: [512, 512, () => fond("f", "#fff27a", "#ffab14", 256, 300, 512, 512) + piece(presse, [480, 0, 960, 990], 256, 230, 596)],
	"miniature-1-presse": [1920, 1080, () => `<clipPath id="g"><path d="M0 0H1040L880 1080H0Z"/></clipPath>${fond("d", "#ff9ab0", "#e8274f", 1500, 620, 1920, 1080)}<g clip-path="url(#g)">${fond("v", "#c9ff8a", "#27b84a", 420, 620, 1920, 1080)}</g><path d="M1040 0L880 1080" stroke="#fff" stroke-width="16"/>`
		+ splat(1500, 700, 390, "#ffd43b") + piece(crepes, [925, 85, 625, 615], 1530, 690, 590, 9)
		+ piece(crepes, [190, 160, 690, 605], 340, 690, 620) + piece(presse, [485, 0, 950, 980], 950, 520, 1070)
		+ title("SQUISH", 420, 240, 200, "#fff", -5) + title("OR SPLAT?", 1470, 240, 158, "#ffe14a", 5)],
	"miniature-2-stand": [1920, 1080, () => view("encore.jpg", [120, 60, 1680, 945], 1080) + title("PRESS", 300, 520, 180, "#fff", -6) + title("AGAIN?", 1620, 520, 170, "#ffe14a", 6)],
	"miniature-3-capsules": [1920, 1080, () => view("capsules.jpg", [90, 76, 1740, 979]) + title("SO MANY PETS!", 960, 210, 200, "#ffe14a")],
	"miniature-4-jouets": [1920, 1080, () => fond("f", "#d9b8ff", "#6a35e0", 960, 620, 1920, 1080) + piece(jouets, [992, 0, 928, 600], 960, 650, 1360) + title("COLLECT 40 TOYS!", 960, 185, 180)],
	"miniature-5-splat": [1920, 1080, () => `<clipPath id="g"><path d="M0 0H1040L880 1080H0Z"/></clipPath><g transform="translate(480 0)">${view("apres.jpg", [500, 380, 1000, 563], 1080)}</g><g clip-path="url(#g)"><g transform="translate(-470 0)">${view("avant.jpg", [260, 150, 1400, 787], 1080)}</g></g><path d="M1040 0L880 1080" stroke="#fff" stroke-width="16"/>`
		+ title("SQUISH", 430, 165, 160, "#fff", -5) + title("SPLAT!", 1500, 230, 230, "#ffe14a", 5)],
};
for (const [name, [width, height, draw]] of Object.entries(PAGE)) {
	shoot(name, width, height, draw());
}
for (const [name, spec] of Object.entries(ITEMS)) {
	shoot(name, 512, 512, item(spec));
}
if (process.argv[2]) {
	edge([...Object.keys(PAGE), ...Object.keys(ITEMS)].map((n) => `<img height="240" style="margin:4px" src="${pathToFileURL(path.join(OUT, n + ".png")).href}">`).join(""), path.resolve(process.argv[2]), 1780, 1010);
}
fs.rmSync(temp, { recursive: true, force: true, maxRetries: 3 });
