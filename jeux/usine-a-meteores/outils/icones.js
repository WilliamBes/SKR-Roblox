// Dessine les icônes de l'interface en PNG dans outils/icones/ : node outils/icones.js [planche.png]
// Chaque icône est une pile de formes (distances signées) sur une grille de 128 unités.
// Après envoi sur Roblox, reporter les id dans Config.Icons.
const fs = require("fs");
const path = require("path");
const zlib = require("zlib");

// BADGES=1 node outils/icones.js : dessine seulement les médaillons des badges, en 512 x 512 (taille demandée par Roblox) dans outils/badges/
const BADGES = process.env.BADGES === "1";
const SIZE = BADGES ? 512 : 256;
const OUTLINE = 6; // épaisseur du contour, en unités
const DARK = [45, 25, 60];
const WHITE = [255, 255, 255];

const circle = (cx, cy, r) => (x, y) => Math.hypot(x - cx, y - cy) - r;
const ring = (cx, cy, r, w) => (x, y) => Math.abs(Math.hypot(x - cx, y - cy) - r) - w;
const box = (cx, cy, hw, hh, r) => (x, y) => {
	const qx = Math.abs(x - cx) - hw + r;
	const qy = Math.abs(y - cy) - hh + r;
	return Math.hypot(Math.max(qx, 0), Math.max(qy, 0)) + Math.min(Math.max(qx, qy), 0) - r;
};
const poly = (round, ...v) => (x, y) => {
	let d = (x - v[0][0]) ** 2 + (y - v[0][1]) ** 2;
	let s = 1;
	for (let i = 0, j = v.length - 1; i < v.length; j = i++) {
		const ex = v[j][0] - v[i][0], ey = v[j][1] - v[i][1];
		const wx = x - v[i][0], wy = y - v[i][1];
		const t = Math.min(1, Math.max(0, (wx * ex + wy * ey) / (ex * ex + ey * ey)));
		d = Math.min(d, (wx - ex * t) ** 2 + (wy - ey * t) ** 2);
		const c = [y >= v[i][1], y < v[j][1], ex * wy > ey * wx];
		if (c.every(Boolean) || !c.some(Boolean)) s = -s;
	}
	return s * Math.sqrt(d) - round;
};
const union = (...f) => (x, y) => Math.min(...f.map((g) => g(x, y)));
const inter = (a, b) => (x, y) => Math.max(a(x, y), b(x, y));

// Fer à cheval de l’aimant : demi-anneau en haut, deux branches droites en dessous
const horseshoe = (x, y) => Math.max(Math.abs((y < 58 ? Math.hypot(x - 64, y - 58) : Math.abs(x - 64)) - 30) - 15, y - 94);
const layer = (sdf, color, outline = true, alpha = 1) => ({ sdf, color, outline, alpha });
const shine = (cx, cy, r) => layer(circle(cx, cy, r), WHITE, false, 0.75);

const PURPLE = [190, 130, 255];
const ICONS = {
	shop: [
		layer(inter(ring(64, 46, 22, 6), box(64, 26, 40, 28, 0)), [255, 215, 90]),
		layer(poly(7, [34, 52], [94, 52], [103, 108], [25, 108]), [255, 120, 150]),
		layer(box(64, 62, 36, 4, 4), [255, 190, 205], false),
		layer(circle(64, 86, 14), [255, 215, 90]),
		shine(40, 72, 6),
	],
	pets: [
		layer(union(circle(64, 84, 25), circle(45, 94, 18), circle(83, 94, 18)), PURPLE),
		layer(circle(25, 62, 13), PURPLE),
		layer(circle(48, 36, 15), PURPLE),
		layer(circle(80, 36, 15), PURPLE),
		layer(circle(103, 62, 13), PURPLE),
		shine(52, 74, 7),
		shine(44, 31, 4),
		shine(76, 31, 4),
	],
	gifts: [
		layer(box(64, 86, 39, 28, 8), [80, 215, 125]),
		layer(union(ring(47, 36, 12, 5), ring(81, 36, 12, 5)), [255, 210, 60]),
		layer(box(64, 56, 47, 11, 6), [110, 235, 150]),
		layer(box(64, 80, 9, 36, 2), [255, 210, 60], false),
		shine(30, 52, 4),
		shine(34, 74, 5),
	],
	coin: [
		layer(circle(64, 64, 50), [255, 190, 30]),
		layer(circle(64, 64, 37), [255, 220, 70], false),
		layer(poly(2, [64, 34], [73, 54], [95, 56], [78, 71], [83, 92], [64, 81], [45, 92], [50, 71], [33, 56], [55, 54]), [255, 245, 170]),
		shine(40, 38, 7),
	],
	gem: [
		layer(poly(3, [36, 28], [92, 28], [112, 54], [64, 108], [16, 54]), [60, 205, 255]),
		layer(poly(0, [46, 32], [82, 32], [76, 54], [52, 54]), [190, 245, 255], false),
		layer(poly(0, [52, 54], [76, 54], [64, 100]), [120, 225, 255], false),
		shine(34, 48, 5),
	],
	bolt: [
		layer(poly(4, [72, 14], [30, 72], [58, 72], [48, 114], [98, 52], [68, 52], [88, 14]), [255, 205, 40]),
		shine(66, 30, 5),
	],
	factory: [
		layer(box(88, 46, 10, 30, 3), [190, 190, 215]),
		layer(circle(88, 18, 10), [225, 225, 240]),
		layer(poly(4, [18, 108], [18, 56], [44, 74], [44, 56], [72, 74], [110, 74], [110, 108]), [255, 140, 50]),
		layer(union(box(36, 92, 7, 8, 2), box(62, 92, 7, 8, 2), box(90, 92, 7, 8, 2)), [255, 240, 150]),
		shine(25, 70, 4),
	],
	magnet: [
		layer(horseshoe, [240, 65, 80]),
		layer(union(box(34, 102, 15, 10, 2), box(94, 102, 15, 10, 2)), [235, 240, 255]),
		shine(40, 36, 6),
	],
};

// Œuf : plus pointu en haut qu'en bas
const egg = (grow = 0) => (x, y) => {
	const ry = y < 70 ? 54 : 42;
	return (Math.hypot((x - 64) / 40, (y - 70) / ry) - 1) * 40 - grow;
};
const spark = (cx, cy, r) =>
	poly(1, [cx, cy - r], [cx + r * 0.3, cy - r * 0.3], [cx + r, cy], [cx + r * 0.3, cy + r * 0.3], [cx, cy + r], [cx - r * 0.3, cy + r * 0.3], [cx - r, cy], [cx - r * 0.3, cy - r * 0.3]);
const onEgg = (sdf, color) => layer(inter(sdf, egg(-3)), color, false);

Object.assign(ICONS, {
	cashbag: [
		layer(poly(5, [46, 18], [82, 18], [72, 42], [56, 42]), [110, 215, 130]),
		layer(union(circle(64, 82, 36), poly(4, [52, 46], [76, 46], [92, 68], [36, 68])), [80, 195, 110]),
		layer(box(64, 45, 19, 6, 5), [255, 210, 60]),
		layer(circle(64, 84, 19), [255, 205, 50]),
		layer(spark(64, 84, 12), [255, 245, 170], false),
		shine(40, 70, 6),
	],
	meteor: [
		layer(poly(6, [14, 16], [66, 34], [108, 66], [54, 106], [34, 62]), [255, 140, 45]),
		layer(poly(3, [34, 34], [70, 50], [84, 68], [56, 84], [48, 56]), [255, 215, 70], false),
		layer(circle(78, 80, 32), [155, 95, 205]),
		layer(union(circle(66, 72, 8), circle(92, 84, 7), circle(74, 96, 5)), [110, 65, 160], false),
		shine(88, 64, 6),
	],
	coins: [
		layer(circle(46, 48, 34), [255, 190, 30]),
		layer(circle(46, 48, 23), [255, 220, 70], false),
		layer(circle(78, 78, 38), [255, 190, 30]),
		layer(circle(78, 78, 27), [255, 220, 70], false),
		layer(spark(78, 78, 19), [255, 245, 170]),
		shine(62, 58, 6),
		shine(30, 34, 5),
	],
	clover: [
		layer(poly(5, [62, 72], [72, 72], [88, 112], [78, 116]), [60, 160, 85]),
		layer(circle(45, 42, 22), [85, 215, 110]),
		layer(circle(83, 42, 22), [85, 215, 110]),
		layer(circle(45, 78, 22), [85, 215, 110]),
		layer(circle(83, 78, 22), [85, 215, 110]),
		layer(circle(64, 60, 10), [170, 245, 175], false),
		shine(38, 34, 6),
	],
	eggBasic: [
		layer(egg(), [255, 200, 130]),
		onEgg(union(circle(46, 76, 12), circle(82, 52, 9), circle(78, 94, 13), circle(58, 36, 6)), [230, 125, 60]),
		shine(50, 48, 7),
	],
	eggCosmic: [
		layer(egg(), [105, 140, 255]),
		onEgg(union(spark(50, 78, 17), spark(82, 56, 11), spark(76, 96, 9), spark(62, 34, 7)), [235, 250, 255]),
		shine(44, 54, 6),
	],
	eggGalaxy: [
		layer(egg(), [135, 65, 205]),
		onEgg((x, y) => Math.abs(y - 74 - (x - 64) * 0.35) - 10, [255, 110, 205]),
		onEgg((x, y) => Math.abs(y - 74 - (x - 64) * 0.35) - 3, [255, 220, 245]),
		onEgg(union(spark(52, 46, 11), spark(80, 56, 7), spark(52, 102, 8)), [255, 235, 150]),
		shine(46, 62, 5),
	],
	eggNebula: [
		layer(egg(), [235, 95, 195]),
		onEgg(union(circle(46, 82, 20), circle(70, 92, 17), circle(86, 74, 12)), [80, 230, 225]),
		onEgg(union(circle(52, 88, 9), circle(72, 98, 7)), [200, 255, 245]),
		onEgg(union(spark(78, 48, 11), spark(52, 40, 7), spark(90, 100, 6)), [255, 245, 255]),
		shine(46, 54, 6),
	],
	eggSolar: [
		layer(egg(), [255, 150, 35]),
		onEgg(union(circle(64, 74, 19), spark(64, 74, 36)), [255, 225, 70]),
		onEgg(circle(64, 74, 11), [255, 250, 190]),
		onEgg(union(circle(40, 106, 12), circle(66, 114, 13), circle(92, 104, 11)), [235, 80, 30]),
		shine(46, 46, 6),
	],
	eggSupernova: [
		layer(egg(), [45, 35, 95]),
		onEgg(union(spark(64, 74, 46), circle(64, 74, 17)), [90, 230, 255]),
		onEgg(union(spark(64, 74, 28), circle(64, 74, 10)), [255, 250, 255]),
		onEgg(union(spark(46, 44, 8), spark(86, 100, 9), spark(44, 102, 6), spark(82, 46, 6)), [255, 130, 220]),
		shine(48, 52, 5),
	],
});


// Médaillons de badges Roblox (rond, symbole au centre)
const medal = (color, inner) => [layer(circle(64, 64, 56), color), layer(circle(64, 64, 45), inner, false)];
const flame = poly(5, [64, 26], [82, 48], [92, 70], [85, 92], [64, 102], [43, 92], [36, 70], [47, 50], [53, 62]);
Object.assign(ICONS, {
	badgeNebula: [
		...medal([235, 95, 195], [120, 50, 150]),
		layer(union(circle(48, 78, 19), circle(72, 86, 16), circle(84, 66, 12)), [80, 230, 225], false),
		layer(union(circle(54, 84, 9), circle(74, 92, 7)), [200, 255, 245], false),
		layer(union(spark(80, 44, 14), spark(46, 42, 9), spark(94, 90, 7)), [255, 245, 255], false),
		shine(36, 40, 6),
	],
	badgeSolar: [
		...medal([255, 150, 35], [150, 50, 30]),
		layer(union(circle(64, 78, 14), spark(64, 78, 30)), [255, 225, 70], false),
		layer(circle(64, 78, 8), [255, 250, 190], false),
		layer(poly(2, [44, 54], [49, 38], [57, 47], [64, 32], [71, 47], [79, 38], [84, 54]), [255, 215, 90]),
		shine(36, 40, 6),
	],
	badgePhoenix: [
		...medal([240, 70, 60], [120, 30, 45]),
		layer(flame, [255, 150, 40]),
		layer(poly(4, [64, 46], [74, 64], [78, 78], [64, 94], [50, 78], [54, 64]), [255, 225, 80], false),
		layer(poly(3, [64, 68], [69, 80], [64, 90], [59, 80]), [255, 250, 200], false),
		shine(38, 38, 6),
	],
	badgePetIndex: [
		...medal([190, 130, 255], [70, 45, 130]),
		layer(union(circle(64, 84, 18), circle(50, 90, 13), circle(78, 90, 13)), [255, 240, 150], false),
		layer(circle(36, 66, 9), [255, 240, 150], false),
		layer(circle(52, 46, 10), [255, 240, 150], false),
		layer(circle(76, 46, 10), [255, 240, 150], false),
		layer(circle(92, 66, 9), [255, 240, 150], false),
		layer(spark(98, 30, 12), [255, 255, 255], false),
		shine(36, 36, 6),
	],
});

const mix = (a, b, t) => a.map((v, i) => v + (b[i] - v) * t);
const clamp = (v) => Math.min(1, Math.max(0, v));

function render(layers) {
	const pixels = Buffer.alloc(SIZE * SIZE * 4);
	const unit = 128 / SIZE;
	for (let py = 0; py < SIZE; py++) {
		for (let px = 0; px < SIZE; px++) {
			const x = (px + 0.5) * unit, y = (py + 0.5) * unit;
			let color = [0, 0, 0], a = 0;
			const over = (c, alpha) => {
				color = color.map((v, i) => c[i] * alpha + v * (1 - alpha));
				a = alpha + a * (1 - alpha);
			};
			for (const l of layers) {
				const d = l.sdf(x, y) / unit;
				if (l.outline) over(DARK, clamp(0.5 - (d - OUTLINE / unit)));
				const t = y / 128;
				const shaded = t < 0.5 ? mix(l.color, WHITE, (0.5 - t) * 0.55) : mix(l.color, DARK, (t - 0.5) * 0.45);
				over(shaded, clamp(0.5 - d) * l.alpha);
			}
			if (a > 0) {
				const i = (py * SIZE + px) * 4;
				for (let c = 0; c < 3; c++) pixels[i + c] = Math.round(color[c] / a);
				pixels[i + 3] = Math.round(a * 255);
			}
		}
	}
	return pixels;
}

const CRC = Array.from({ length: 256 }, (_, n) => {
	let c = n;
	for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
	return c >>> 0;
});
function chunk(type, data) {
	const body = Buffer.concat([Buffer.from(type), data]);
	let c = 0xffffffff;
	for (const byte of body) c = CRC[(c ^ byte) & 255] ^ (c >>> 8);
	const out = Buffer.alloc(body.length + 8);
	out.writeUInt32BE(data.length, 0);
	body.copy(out, 4);
	out.writeUInt32BE((c ^ 0xffffffff) >>> 0, body.length + 4);
	return out;
}
function png(width, height, rgba) {
	const header = Buffer.alloc(13);
	header.writeUInt32BE(width, 0);
	header.writeUInt32BE(height, 4);
	header.set([8, 6, 0, 0, 0], 8);
	const rows = Buffer.alloc(height * (width * 4 + 1));
	for (let y = 0; y < height; y++) rgba.copy(rows, y * (width * 4 + 1) + 1, y * width * 4, (y + 1) * width * 4);
	return Buffer.concat([
		Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]),
		chunk("IHDR", header),
		chunk("IDAT", zlib.deflateSync(rows, { level: 9 })),
		chunk("IEND", Buffer.alloc(0)),
	]);
}

const out = path.join(__dirname, BADGES ? "badges" : "icones");
fs.mkdirSync(out, { recursive: true });
const names = Object.keys(ICONS).filter((name) => name.startsWith("badge") === BADGES);
// Troisième argument facultatif : les seules icônes à mettre sur la planche, séparées par des virgules
const wanted = process.argv[3] ? process.argv[3].split(",") : names;
const images = names.map((name) => {
	const pixels = render(ICONS[name]);
	fs.writeFileSync(path.join(out, name + ".png"), png(SIZE, SIZE, pixels));
	return pixels;
});

// Planche de contrôle facultative : les icônes côte à côte, 4 par ligne
if (process.argv[2]) {
	const width = SIZE * 4, height = SIZE * Math.ceil(wanted.length / 4);
	const sheet = Buffer.alloc(width * height * 4);
	wanted.map((name) => images[names.indexOf(name)]).forEach((pixels, n) => {
		for (let y = 0; y < SIZE; y++) {
			pixels.copy(sheet, ((Math.floor(n / 4) * SIZE + y) * width + (n % 4) * SIZE) * 4, y * SIZE * 4, (y + 1) * SIZE * 4);
		}
	});
	fs.writeFileSync(process.argv[2], png(width, height, sheet));
}
console.log(names.join(" "));
