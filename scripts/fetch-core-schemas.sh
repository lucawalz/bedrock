#!/usr/bin/env bash
set -euo pipefail

. "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"

[ "$#" -eq 2 ] || fail "usage: fetch-core-schemas.sh <commit> <absolute directory>"
[[ "$1" =~ ^[0-9a-f]{40}$ ]] || fail "commit must be a full SHA, got '$1'"
[[ "$2" = /* ]] || fail "directory must be an absolute path, got '$2'"

git init -q "$2"
git -C "$2" remote add origin https://github.com/yannh/kubernetes-json-schema
git -C "$2" sparse-checkout set "$(core_schema_directory)"
git -C "$2" fetch -q --depth=1 --filter=blob:none origin "$1"
git -C "$2" checkout -q FETCH_HEAD
