// Hook PostToolUse : lance selene sur le fichier .luau qui vient d'être modifié.
// Silencieux si tout va bien. Sinon renvoie les problèmes à Claude (code 2).
const { execFileSync } = require("child_process");
const path = require("path");

let input = "";
process.stdin.on("data", (chunk) => (input += chunk));
process.stdin.on("end", () => {
	let file;
	try {
		file = JSON.parse(input).tool_input?.file_path;
	} catch {
		process.exit(0);
	}
	if (!file || !file.endsWith(".luau")) process.exit(0);

	const root = path.resolve(__dirname, "..", "..");
	const rel = path.relative(root, file).split(path.sep).join("/");
	if (rel.startsWith("..") || /\/outils\//.test(rel)) process.exit(0);

	try {
		execFileSync("selene", [rel, "--display-style=quiet"], { cwd: root, stdio: "pipe" });
	} catch (err) {
		const out = String(err.stdout || "")
			.split("\n")
			.filter((l) => /(error|warning)\[/.test(l))
			.join("\n");
		if (out) {
			process.stderr.write(`selene :\n${out}\n`);
			process.exit(2);
		}
	}
	process.exit(0);
});
