#!/usr/bin/env bash
# Résumé d'une livraison sous le graphe du run livrer, dans l'ordre de lecture : la prod (PR à fusionner, ou prod
# vérifiée), les tests, les fumées, l'image. Écrit par le dernier job (PR prod ouverte, puis fumée prod après la
# fusion), en annotations (dans cet ordre) et en tableau dans le résumé du run.
#   APP=… ETAPE=attente|prod PR=<url ou vide> TESTS="<réussis> <sautés> <en échec> <total>" IMAGE=nom:tag@digest resume.sh
set -euo pipefail
read -r reussis sautes echecs total <<<"${TESTS:-? ? ? ?}"
dev="https://$APP-dev.alson-lab.fr" prod="https://$APP.alson-lab.fr"
if [ "$ETAPE" = prod ]; then
  tete="validée et vérifiée, $prod" fumee_prod="vérifiée, $prod"
else
  tete="${PR:+à fusionner pour valider la prod : $PR}"; tete="${tete:-rien à proposer, la prod a déjà cette image}"
  fumee_prod="en attente de la fusion de la PR prod"
fi
lignes=(
  "PR prod|$tete"
  "Tests|$reussis réussis, $sautes sautés, $echecs en échec (sur $total)"
  "Fumée dev|vérifiée, $dev"
  "Fumée prod|$fumee_prod"
  "Image|$IMAGE"
)
for l in "${lignes[@]}"; do echo "::notice title=${l%%|*}::${l#*|}"; done
[ -z "${GITHUB_STEP_SUMMARY:-}" ] || {
  printf '### Livraison de %s\n\n| Étape | Résultat |\n|---|---|\n' "$APP"
  for l in "${lignes[@]}"; do printf '| **%s** | %s |\n' "${l%%|*}" "${l#*|}"; done
} >>"$GITHUB_STEP_SUMMARY"
