
set -euo pipefail
ENVIRONMENT="${1:?usage: tf-outputs.sh <dev|prod>}"
: "${TF_STATE_SA:?TF_STATE_SA is not set}"

TMP="$(mktemp)"
trap 'rm -f "$TMP"' EXIT
az storage blob download --auth-mode login --account-name "$TF_STATE_SA" \
  --container-name tfstate --name "${ENVIRONMENT}.tfstate" --file "$TMP" --only-show-errors -o none

python3 - "$TMP" <<'PY'
import json, shlex, sys
state = json.load(open(sys.argv[1]))
for name, out in sorted(state.get("outputs", {}).items()):
    if out.get("sensitive"):
        continue
    print(f"export TFO_{name.upper()}={shlex.quote(str(out['value']))}")
PY
