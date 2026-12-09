#!/usr/bin/env bash
# Vérifie le code sans lancer Studio : lint (selene), types (luau-lsp) et tests (luau).
# N'affiche que les problèmes, puis une ligne de résumé. Code de sortie 1 si un problème.
#
# Usage : ./outils/verifier.sh [jeu]          vérifie un jeu (défaut : tous)
#         ./outils/verifier.sh [jeu] --baseline  accepte les erreurs de types actuelles
#
# Les erreurs de types déjà connues sont dans jeux/<jeu>/outils/types-baseline.txt :
# seules les nouvelles sont affichées.
set -u
cd "$(dirname "$0")/.."

JEUX=()
BASELINE=0
for arg in "$@"; do
	case "$arg" in
	--baseline) BASELINE=1 ;;
	*) JEUX+=("$arg") ;;
	esac
done
if [ ${#JEUX[@]} -eq 0 ]; then
	for d in jeux/*/; do JEUX+=("$(basename "$d")"); done
fi

DEFS=".cache/globalTypes.d.luau"
if [ ! -f "$DEFS" ]; then
	mkdir -p .cache
	curl -sfL -o "$DEFS" https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/main/scripts/globalTypes.d.luau ||
		{ echo "Impossible de télécharger les types Roblox"; exit 1; }
fi

PROBLEMES=0

# 1. Lint
SORTIE=$(selene commun "${JEUX[@]/#/jeux/}" --display-style=quiet 2>&1 | grep -E '(error|warning)\[')
if [ -n "$SORTIE" ]; then
	echo "$SORTIE"
	PROBLEMES=$((PROBLEMES + $(echo "$SORTIE" | wc -l)))
fi

# 2. Types (nouvelles erreurs seulement)
for jeu in "${JEUX[@]}"; do
	dir="jeux/$jeu"
	(cd "$dir" && rojo sourcemap default.project.json -o sourcemap.json >/dev/null 2>&1)
	actuel=$(cd "$dir" && luau-lsp analyze --sourcemap=sourcemap.json --definitions="../../$DEFS" \
		--platform=roblox src ../../commun/shared ../../commun/server 2>&1 |
		grep -E 'TypeError|SyntaxError' |
		sed -E 's/^.*[\\/](commun|src)[\\/]/\1\//; s/\\/\//g; s/ \[[^]]*\]\([0-9]+,[0-9]+\)//' | sort -u)
	base="$dir/outils/types-baseline.txt"
	if [ "$BASELINE" = 1 ]; then
		mkdir -p "$dir/outils"
		printf '%s\n' "$actuel" | sed '/^$/d' >"$base"
		echo "Baseline $jeu : $(wc -l <"$base") erreur(s) acceptée(s)"
		continue
	fi
	[ -f "$base" ] || touch "$base"
	nouvelles=$(comm -23 <(printf '%s\n' "$actuel" | sed '/^$/d') <(tr -d '\r' <"$base" | sort -u))
	if [ -n "$nouvelles" ]; then
		echo "[$jeu] nouvelles erreurs de types :"
		echo "$nouvelles"
		PROBLEMES=$((PROBLEMES + $(echo "$nouvelles" | wc -l)))
	fi
done

[ "$BASELINE" = 1 ] && exit 0

# 3. Tests hors Studio (fichiers *.test.luau)
TESTS=$(find commun "${JEUX[@]/#/jeux/}" -name '*.test.luau' 2>/dev/null)
NB_TESTS=0
for t in $TESTS; do
	NB_TESTS=$((NB_TESTS + 1))
	sortie=$(luau "$t" 2>&1) || {
		echo "[test] $t"
		echo "$sortie" | head -10
		PROBLEMES=$((PROBLEMES + 1))
	}
done

# 4. Version : une branche (hors main) doit avoir ajouté une entrée dans le Changelog du jeu
BRANCHE=$(git rev-parse --abbrev-ref HEAD 2>/dev/null)
if [ -n "$BRANCHE" ] && [ "$BRANCHE" != "main" ]; then
	for jeu in "${JEUX[@]}"; do
		fichier="jeux/$jeu/src/shared/Changelog.luau"
		[ -f "$fichier" ] || continue
		# Jeu non modifié par la branche : pas de nouvelle version à exiger.
		git diff --quiet main...HEAD -- "jeux/$jeu" 2>/dev/null && continue
		actuelle=$(grep -m1 -oE 'version = "[0-9.]+"' "$fichier" | grep -oE '[0-9.]+')
		sur_main=$(git show "main:$fichier" 2>/dev/null | grep -m1 -oE 'version = "[0-9.]+"' | grep -oE '[0-9.]+')
		# Deux personnes peuvent avoir pris la même version : celle de la branche doit dépasser celle de main.
		if [ -n "$sur_main" ] && { [ "$actuelle" = "$sur_main" ] || [ "$(printf '%s\n%s\n' "$sur_main" "$actuelle" | sort -V | tail -1)" != "$actuelle" ]; }; then
			echo "[$jeu] version $actuelle pas au-dessus de celle de main ($sur_main) : ajouter ou corriger l'entrée en tête de $fichier"
			PROBLEMES=$((PROBLEMES + 1))
		fi
	done
fi

if [ "$PROBLEMES" -gt 0 ]; then
	echo "ÉCHEC : $PROBLEMES problème(s)"
	exit 1
fi
echo "OK : lint, types et $NB_TESTS fichier(s) de test"
