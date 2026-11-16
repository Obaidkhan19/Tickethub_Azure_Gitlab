
set -euo pipefail
HOST="${1:?usage: smoke-test.sh <host>}"
curl_ok() { curl -fsSk --retry 30 --retry-delay 10 --retry-all-errors --max-time 30 "$@"; }

echo "API health:";    curl_ok "https://$HOST/api/health"; echo
echo "API events:";    curl_ok "https://$HOST/api/events" | head -c 300; echo
echo "Frontend home:"; curl_ok -o /dev/null -w '%{http_code}\n' "https://$HOST/"
echo "Smoke test passed"
