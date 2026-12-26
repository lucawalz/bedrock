#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."

# resolves alert selectors against live Prometheus, so it cannot run offline
live_only_check=scripts/check-alert-selectors.sh
max_jobs="$(getconf _NPROCESSORS_ONLN)"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/logs"

catalog_commit="$(yq '.runs.steps[] | select(.name == "Fetch the CRD schema catalog") | .env.CRDS_CATALOG_COMMIT' .github/actions/manifest-tools/action.yml)"
git init -q "$work/catalog"
git -C "$work/catalog" fetch -q --depth=1 https://github.com/datreeio/CRDs-catalog "$catalog_commit"
git -C "$work/catalog" checkout -q FETCH_HEAD
export KUBECONFORM_SCHEMA_LOCATION="$work/catalog/{{.Group}}/{{.ResourceKind}}_{{.ResourceAPIVersion}}.json"

core_schemas_commit="$(yq '.runs.steps[] | select(.name == "Fetch the core Kubernetes schemas") | .env.CORE_SCHEMAS_COMMIT' .github/actions/manifest-tools/action.yml)"
bash scripts/fetch-core-schemas.sh "$core_schemas_commit" "$work/core-schemas"
export KUBECONFORM_CORE_SCHEMAS="$work/core-schemas"

rendered="$work/rendered"
schemas="$work/crd-schemas"
echo "Rendering the Helm releases and deriving CRD schemas"
if ! { RENDER_OUTPUT_DIR="$rendered" bash scripts/render-helm-releases.sh \
  && bash scripts/gen-crd-schemas.sh "$schemas" kubernetes "$rendered"; } > "$work/render.log" 2>&1; then
  cat "$work/render.log" >&2
  exit 1
fi

helm_checks() {
  bash scripts/apply-policies.sh "$1" && bash scripts/check-crd-charts.sh
}

names=()
start() {
  local name="$1"
  shift
  while [ "$(jobs -rp | wc -l)" -ge "$max_jobs" ]; do
    wait -n || true
  done
  names+=("$name")
  ( rc=0; "$@" > "$work/logs/${#names[@]}.log" 2>&1 || rc=$?; echo "$rc" > "$work/logs/${#names[@]}.rc" ) &
}

start check-manifests.sh bash scripts/check-manifests.sh "$schemas" "$rendered"
start validate-substitution.sh bash scripts/validate-substitution.sh "$schemas"
start check-namespace-lists.sh bash scripts/check-namespace-lists.sh "$rendered"
start check-crd-order.sh bash scripts/check-crd-order.sh "$rendered"
start "apply-policies.sh and check-crd-charts.sh" helm_checks "$rendered"
start "kyverno test" kyverno test tests/policies/
for check in scripts/check-*.sh; do
  case "$check" in
    "$live_only_check" | scripts/check-manifests.sh | scripts/check-namespace-lists.sh | scripts/check-crd-order.sh | scripts/check-crd-charts.sh) continue ;;
  esac
  start "${check#scripts/}" bash "$check"
done
wait

failed=()
for i in "${!names[@]}"; do
  n=$((i + 1))
  if [ "$(cat "$work/logs/$n.rc")" != 0 ]; then
    failed+=("${names[$i]}")
    echo "== ${names[$i]}" >&2
    tail -n 20 "$work/logs/$n.log" >&2
  fi
done

if [ "${#failed[@]}" -gt 0 ]; then
  echo "These checks failed:" >&2
  printf '  - %s\n' "${failed[@]}" >&2
  exit 1
fi
echo "Every check passed (${#names[@]} checks)."
