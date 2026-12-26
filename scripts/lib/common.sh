#!/usr/bin/env bash

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$repo_root" || exit 1

fail() {
  echo "FAIL: $*" >&2
  exit 1
}

KUBE_VERSION=1.35.0

core_schema_directory() {
  printf 'v%s-standalone-strict\n' "${1:-$KUBE_VERSION}"
}

core_schema_location() {
  local version="${1:-$KUBE_VERSION}" checkout="${KUBECONFORM_CORE_SCHEMAS:-}" directory
  if [ -z "$checkout" ]; then
    echo default
    return
  fi
  directory="$(core_schema_directory "$version")"
  [ -d "$checkout/$directory" ] || fail "$checkout holds no core schemas for Kubernetes $version"
  printf '%s\n' "$checkout/$directory/{{.ResourceKind}}{{.KindSuffix}}.json"
}

CHART_ATTEMPTS=4
CHART_RETRY_SECONDS="${CHART_RETRY_SECONDS:-5}"
chart_retries_left=12

template_chart() {
  local output="$1" attempt
  shift
  for ((attempt = 1; ; attempt++)); do
    helm template "$@" > "$output" && return
    [ "$attempt" -lt "$CHART_ATTEMPTS" ] && [ "$chart_retries_left" -gt 0 ] || return 1
    chart_retries_left=$((chart_retries_left - 1))
    sleep "$CHART_RETRY_SECONDS"
  done
}

require_tools() {
  local tool
  for tool in "$@"; do
    if ! command -v "$tool" >/dev/null 2>&1; then
      echo "$tool is not on PATH; enter the dev shell or install it" >&2
      exit 1
    fi
  done
}

# shellcheck disable=SC2034
compare_sets() {
  local present="$1" listed="$2" missing_message="$3" dangling_message="$4"
  local missing dangling

  missing="$(comm -23 "$present" "$listed")"
  if [ -n "$missing" ]; then
    echo "$missing_message"
    printf '%s\n' "$missing" | sed 's/^/  - /'
    status=1
  fi

  dangling="$(comm -13 "$present" "$listed")"
  if [ -n "$dangling" ]; then
    echo "$dangling_message"
    printf '%s\n' "$dangling" | sed 's/^/  - /'
    status=1
  fi
}

flux_kustomization_paths() {
  grep -rl "kustomize.toolkit.fluxcd.io" "$1" --include="*.yaml" \
    | xargs yq -N 'select(.kind == "Kustomization" and .apiVersion == "kustomize.toolkit.fluxcd.io/v1") | .spec.path' \
    | grep "^\./$1/" | sort -u
}

# shellcheck disable=SC2016
workload_images() {
  yq -N '
    (select(.kind == "Deployment" or .kind == "StatefulSet" or .kind == "DaemonSet" or .kind == "Job" or .kind == "CronJob" or .kind == "Pod")
      | (.spec.jobTemplate.spec.template.spec // .spec.template.spec // .spec) as $pod
      | (($pod.initContainers // []) + ($pod.containers // []))[]
      | .image),
    (select(.apiVersion == "monitoring.coreos.com/*" and .spec.image != null) | .spec.image),
    (select(.apiVersion == "postgresql.cnpg.io/*" and .spec.imageName != null) | .spec.imageName)
  ' "$@"
}

# k3s hashes the DER of the root certificate when the served CA bundle holds a chain.
k3s_ca_hash() {
  openssl x509 -in "$1" -outform DER | openssl dgst -sha256 -r | cut -d' ' -f1
}

admin_kubeconfig_path() {
  printf '%s\n' "${BEDROCK_ADMIN_KUBECONFIG:-/Volumes/bedrock-keys/bedrock/kubeconfig-admin.yaml}"
}

age_key_matches_recipients() {
  local key_file="$1" recipients="$2" public_key
  public_key="$(age-keygen -y "$key_file")" || return 1
  tr -d ' \n' <<< "$recipients" | tr ',' '\n' | grep -qxF "$public_key"
}

rebuild_keys_dir() {
  printf '%s/rebuild-keys\n' "$(stick_root)"
}

SECRETIVE_AGENT_SOCKET="$HOME/Library/Containers/com.maxgoedjen.Secretive.SecretAgent/Data/socket.ssh"

stick_root() {
  printf '%s\n' "${BEDROCK_STICK_ROOT:-/Volumes/bedrock-keys/bedrock}"
}

open_ssh_session() {
  local name="$1" persist="$2" option
  ssh_session_dir="$(mktemp -d "/tmp/$name.XXXXXX")"
  ssh_session_options=(
    "IdentityAgent=$SECRETIVE_AGENT_SOCKET"
    "IdentityFile=$repo_root/hosts/common/estate-root.pub"
    IdentitiesOnly=yes
    ControlMaster=auto
    "ControlPath=$ssh_session_dir/%C"
    "ControlPersist=$persist"
  )
  ssh_session_args=()
  for option in "${ssh_session_options[@]}"; do ssh_session_args+=(-o "$option"); done
}

pin_node_host_key() {
  local address="$1" host_public_key="$2" known_hosts="$ssh_session_dir/known_hosts"
  printf '%s %s\n' "$address" "$(cut -d' ' -f1,2 "$host_public_key")" > "$known_hosts"
  ssh_session_args+=(-o StrictHostKeyChecking=yes -o "UserKnownHostsFile=$known_hosts")
}

close_ssh_session() {
  ssh "${ssh_session_args[@]}" -O exit "$1" 2>/dev/null || true
  rm -rf "$ssh_session_dir"
}

node_address() {
  nix eval --raw --file "$repo_root/lib/inventory.nix" --apply \
    'inventory: builtins.concatStringsSep "\n" (builtins.attrValues (builtins.mapAttrs (name: node: name + " " + node.address) inventory.nodes))' \
    | awk -v node="$1" '$1 == node { print $2 }'
}

secret_rules() {
  nix eval --json --file "$repo_root/secrets/secrets.nix"
}

secret_recipients() {
  jq -r --arg file "$2" '.[$file].publicKeys[]' <<< "$1"
}

age_stanza_count() {
  awk '/^---/ { exit } /^-> / { count++ } END { print count + 0 }' "$1"
}

TPM2_BOOT_PCRS=(0 7)
TPM2_VOLUME_KEY_PCR=15
TPM2_PCR_BANK=sha256
SHA256_HEX_LENGTH=64

tpm2_unlock_pcrs() {
  local pcr policy=""
  [ "$#" -gt 0 ] || set -- "${TPM2_BOOT_PCRS[@]}"
  for pcr in "$@"; do policy+="$pcr:$TPM2_PCR_BANK+"; done
  printf '%s%s:%s=%0*d\n' "$policy" "$TPM2_VOLUME_KEY_PCR" "$TPM2_PCR_BANK" "$SHA256_HEX_LENGTH" 0
}

luks_has_token() {
  grep -Eq "^[[:space:]]+[0-9]+: $1\$" <<< "$2"
}

stick_host_key() {
  printf '%s/hosts/%s/etc/ssh/ssh_host_ed25519_key\n' "$(rebuild_keys_dir)" "$1"
}

stick_host_is_recipient() {
  secret_recipients "$1" "$2" | cut -d' ' -f1,2 | grep -qxF "$(cut -d' ' -f1,2 "$(stick_host_key "$3").pub")"
}

stick_hosts() {
  find "$(rebuild_keys_dir)/hosts" -mindepth 1 -maxdepth 1 -type d -exec basename {} \; | sort
}

LONGHORN_NAMESPACE=longhorn-system

longhorn_volume_manifest() {
  local name="$1" backup_url="$2" size="$3" replicas="$4" access_mode="$5"
  cat <<MANIFEST
apiVersion: longhorn.io/v1beta2
kind: Volume
metadata:
  name: ${name}
  namespace: ${LONGHORN_NAMESPACE}
spec:
  fromBackup: "${backup_url}"
  size: "${size}"
  numberOfReplicas: ${replicas}
  dataEngine: v1
  frontend: blockdev
  accessMode: ${access_mode}
  encrypted: true
MANIFEST
}

longhorn_volume_status() {
  kubectl get volumes.longhorn.io "$1" -n "$LONGHORN_NAMESPACE" -o jsonpath="{.status.$2}"
}

longhorn_restore_finished() {
  [ "$(kubectl get volumes.longhorn.io "$1" -n "$LONGHORN_NAMESPACE" \
    -o jsonpath='{.status.restoreInitiated} {.status.restoreRequired} {.status.state}')" = "true false detached" ]
}

wait_until() {
  local timeout="$1" poll="$2" description="$3" waited=0
  shift 3
  until "$@"; do
    [ "$waited" -lt "$timeout" ] || fail "$description did not happen within ${timeout}s"
    sleep "$poll"
    waited=$((waited + poll))
  done
}
