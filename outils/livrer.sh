#!/usr/bin/env bash
# Livre la branche courante : récupère main, l'intègre à la branche (conflits possibles),
# vérifie, pousse la branche, ouvre une pull request puis la fusionne tout de suite dans main
# en UN SEUL commit (squash), sans attendre de validation.
# S'arrête à la première erreur. Tout doit être commité avant.
# Code de sortie 2 : conflits à résoudre (voir « Conflits » dans CLAUDE.md), puis relancer.
#
# Variable facultative : LIVRER_PR_ENTETE = texte placé tout en haut de la description de la PR.
#
# Usage : ./outils/livrer.sh
set -u
cd "$(dirname "$0")/.."

echec() {
	echo "ÉCHEC : $1"
	exit 1
}

BRANCHE=$(git rev-parse --abbrev-ref HEAD) || echec "pas de dépôt git"
TYPE=${BRANCHE%%/*}
case "$BRANCHE" in
feat/* | fix/* | docs/* | chore/*) ;;
*) echec "branche « $BRANCHE » : attendu feat/…, fix/…, docs/… ou chore/…" ;;
esac

if git rev-parse -q --verify MERGE_HEAD >/dev/null; then
	RESTANTS=$(git diff --name-only --diff-filter=U)
	if [ -n "$RESTANTS" ]; then
		echo "$RESTANTS" | sed 's/^/  conflit : /'
		echec "des conflits ne sont pas résolus (voir « Conflits » dans CLAUDE.md)"
	fi
	echec "la fusion avec main est résolue mais pas terminée : git commit --no-edit, puis relancer"
fi
if [ -n "$(git status --porcelain)" ]; then
	git status --short
	echec "des changements ne sont pas commités"
fi

# 1. Récupérer main depuis GitHub (avance rapide seulement : jamais de réécriture).
git fetch -q origin || echec "GitHub est injoignable (connexion ?) : rien n'a été fusionné"
git fetch -q origin main:main || echec "main local a des commits que GitHub n'a pas : ne rien forcer, demander à l'utilisateur"

# 2. Intégrer main dans la branche : les conflits se règlent ici, pas sur main.
if ! git merge -q -m "chore: intègre main dans $BRANCHE" main; then
	CONFLITS=$(git diff --name-only --diff-filter=U)
	if [ -n "$CONFLITS" ]; then
		echo "CONFLITS : main contient des changements qui touchent les mêmes lignes que cette branche."
		echo "$CONFLITS" | sed 's/^/  conflit : /'
		echo "À faire : résoudre chaque fichier (voir « Conflits » dans CLAUDE.md), git add, git commit --no-edit, puis relancer ./outils/livrer.sh"
		exit 2
	fi
	git merge --abort 2>/dev/null
	echec "impossible d'intégrer main dans la branche, fusion annulée"
fi

# 3. Vérifier le résultat de l'intégration.
./outils/verifier.sh || echec "verifier.sh, rien n'a été fusionné"

# 4. Pousser la branche, ouvrir la pull request (ou reprendre celle déjà ouverte), puis la fusionner
# en squash : un seul commit par tâche dans main. Le titre est celui du premier commit de la branche,
# les autres commits (hors intégrations de main) sont listés dans le détail.
command -v gh >/dev/null || echec "l'outil gh (GitHub) est absent : impossible d'ouvrir la pull request"
DEPOT=$(git remote get-url origin | sed -E 's#^(https://github.com/|git@github.com:)##; s#\.git$##')
PROPRIO=${DEPOT%%/*}
TITRE=$(git log --no-merges --reverse --format=%s "main..$BRANCHE" | head -1)
[ -n "$TITRE" ] || TITRE="$TYPE: fusionne $BRANCHE"
DETAIL=$(git log --no-merges --reverse --format='- %s' "main..$BRANCHE" | tail -n +2)

git push -q -u origin "$BRANCHE" || echec "push de la branche refusé (GitHub injoignable, ou la branche distante a du travail que tu n'as pas) : ne rien forcer"

NUM=$(gh api -X GET "repos/$DEPOT/pulls" -f state=open -f head="$PROPRIO:$BRANCHE" --jq '.[0].number // empty') || echec "impossible de lire les pull requests sur GitHub"
if [ -z "$NUM" ]; then
	CORPS="${LIVRER_PR_ENTETE:+$LIVRER_PR_ENTETE

}${DETAIL:-Voir le titre.}"
	NUM=$(gh api -X POST "repos/$DEPOT/pulls" -f title="$TITRE" -f head="$BRANCHE" -f base=main -f body="$CORPS" --jq .number) || echec "impossible d'ouvrir la pull request"
fi
echo "Pull request n°$NUM ouverte, fusion en cours"

if ! gh api -X PUT "repos/$DEPOT/pulls/$NUM/merge" -f merge_method=squash -f commit_title="$TITRE" -f commit_message="$DETAIL" >/dev/null; then
	echec "la pull request n°$NUM n'a pas pu être fusionnée (changements arrivés entre-temps, ou contrôle en échec) : relancer livrer.sh"
fi

# 5. Remettre main local à jour (avance rapide) et supprimer la branche distante, devenue inutile.
git fetch -q origin main:main || echec "pull request n°$NUM fusionnée, mais main local n'a pas pu être mis à jour : ne rien forcer"
git push -q origin --delete "$BRANCHE" 2>/dev/null
git checkout -q main || echec "impossible de passer sur main"

echo "OK : $BRANCHE fusionnée dans main via la pull request n°$NUM"
