#!/usr/bin/env bash
set -euo pipefail

. "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"

fail=0

# A literal '$' in a substituted file is consumed by Flux postBuild envsubst unless doubled as '$$'.
# shellcheck disable=SC2016
if grep -RInE '\$([^${]|$)' kubernetes/apps/*/app 2>/dev/null | grep -vE '\$\$'; then
  echo "unescaped '\$' will be mangled by postBuild substitution; escape as '\$\$'"
  fail=1
fi

derived_schemas="${1:-}"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

mkdir "$work/schema-cache"
schema_args=(-cache "$work/schema-cache")
if [ -n "$derived_schemas" ]; then
  schema_args+=(-schema-location "$derived_schemas/{{.Group}}/{{.ResourceKind}}_{{.ResourceAPIVersion}}.json")
fi
if [ -n "${KUBECONFORM_SCHEMA_LOCATION:-}" ]; then
  schema_args+=(-schema-location "$KUBECONFORM_SCHEMA_LOCATION")
fi
core_schemas="$(core_schema_location)"
schema_args+=(-schema-location "$core_schemas" -kubernetes-version "$KUBE_VERSION")

has_kubeconform=0
if command -v kubeconform >/dev/null 2>&1; then
  has_kubeconform=1
else
  echo "kubeconform not found; rendering without schema validation"
fi

find kubernetes/apps -name ks.yaml > "$work/definitions"
find kubernetes/clusters/home/config -name "*.yaml" >> "$work/definitions"

while read -r definition; do
  while read -r name; do
    [ -n "$name" ] || continue

    path="$(NAME="$name" yq -N '
      select(.kind == "Kustomization" and .metadata.name == strenv(NAME)) | .spec.path
    ' "$definition" | awk 'NF { print; exit }')"
    path="${path#./}"

    if [ ! -d "$path" ]; then
      echo "Kustomization $name points at missing path $path" >&2
      fail=1
      continue
    fi

    echo "Rendering $name from $path"
    if [ "$has_kubeconform" -eq 1 ]; then
      flux build kustomization "$name" \
        --path "$path" \
        --kustomization-file "$definition" \
        --dry-run \
        | kubeconform -strict -ignore-missing-schemas "${schema_args[@]}" -summary || fail=1
    else
      flux build kustomization "$name" \
        --path "$path" \
        --kustomization-file "$definition" \
        --dry-run >/dev/null || fail=1
    fi
  done < <(yq -N '
    select(.kind == "Kustomization" and .spec.sourceRef.name == "flux-system") | .metadata.name
  ' "$definition")
done < "$work/definitions"

exit "$fail"
