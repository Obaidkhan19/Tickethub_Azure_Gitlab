
set -euo pipefail
APP="tickethub-${1:?usage: wait-for-argocd.sh <env> [timeout]}"
TIMEOUT="${2:-900}"
END=$((SECONDS + TIMEOUT))
while (( SECONDS < END )); do
  STATE="$(kubectl -n argocd get application "$APP" -o jsonpath='{.status.sync.status}/{.status.health.status}' 2>/dev/null || true)"
  echo "$(date +%T) $APP: ${STATE:-unknown}"
  [[ "$STATE" == "Synced/Healthy" ]] && exit 0
  sleep 15
done
echo "Timed out waiting for $APP" >&2
kubectl -n argocd get application "$APP" -o yaml | tail -n 60 >&2 || true
exit 1
