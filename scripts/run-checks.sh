#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."

# resolves alert selectors against live Prometheus, so it cannot run offline
live_only_check=scripts/check-alert-selectors.sh

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

catalog_commit="$(yq '.runs.steps[] | select(.name == "Fetch the CRD schema catalog") | .env.CRDS_CATALOG_COMMIT' .github/actions/manifest-tools/action.yml)"
git init -q "$work/catalog"
git -C "$work/catalog" fetch -q --depth=1 https://github.com/datreeio/CRDs-catalog "$catalog_commit"
git -C "$work/catalog" checkout -q FETCH_HEAD
export KUBECONFORM_SCHEMA_LOCATION="$work/catalog/{{.Group}}/{{.ResourceKind}}_{{.ResourceAPIVersion}}.json"

failed=()
run() {
  echo "Running $*"
  if ! "$@" >"$work/log" 2>&1; then
    failed+=("$*")
    tail -n 20 "$work/log" >&2
  fi
}

run env RENDER_OUTPUT_DIR="$work/rendered" bash scripts/render-helm-releases.sh
run bash scripts/gen-crd-schemas.sh "$work/crd-schemas" kubernetes "$work/rendered"
run bash scripts/check-manifests.sh "$work/crd-schemas" "$work/rendered"
run bash scripts/validate-substitution.sh "$work/crd-schemas"
for check in scripts/check-*.sh; do
  case "$check" in
    "$live_only_check" | scripts/check-manifests.sh) continue ;;
  esac
  run bash "$check"
done
run bash scripts/apply-policies.sh
run kyverno test tests/policies/

if [ "${#failed[@]}" -gt 0 ]; then
  echo "These checks failed:" >&2
  printf '  - %s\n' "${failed[@]}" >&2
  exit 1
fi
echo "Every check passed."
