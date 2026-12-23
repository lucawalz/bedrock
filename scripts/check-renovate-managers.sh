#!/usr/bin/env bash
set -euo pipefail

. "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"

require_tools python3

python3 <<'PY'
import fnmatch
import json
import re
import subprocess
import sys

config_path = "renovate.json"
tracked = subprocess.run(["git", "ls-files", "-z"], capture_output=True, check=True).stdout
paths = [p for p in tracked.decode().split("\0") if p]

with open(config_path) as handle:
    config = json.load(handle)

status = 0


def to_python_regex(pattern):
    return re.compile(pattern.replace("(?<", "(?P<").replace("(?P<=", "(?<="))


PYTHON_FLAGS = {"i": "i", "m": "m", "s": "s"}


def strip_delimiters(pattern):
    delimited = re.fullmatch(r"/(.*)/([a-z]*)", pattern, re.DOTALL)
    if not delimited:
        return pattern
    body, flags = delimited.groups()
    unknown = [f for f in flags if f not in PYTHON_FLAGS]
    if unknown:
        raise SystemExit(f"Unsupported regex flag {''.join(unknown)!r} in pattern: {pattern}")
    return f"(?{''.join(PYTHON_FLAGS[f] for f in flags)}){body}" if flags else body


for index, manager in enumerate(config.get("customManagers", [])):
    label = manager.get("description", f"custom manager {index}")
    file_patterns = [to_python_regex(strip_delimiters(p)) for p in manager["managerFilePatterns"]]
    matched = [p for p in paths if any(r.search(p) for r in file_patterns)]

    if not matched:
        print(f"No file matches managerFilePatterns of: {label}")
        status = 1
        continue

    contents = {}
    for path in matched:
        try:
            contents[path] = open(path, encoding="utf-8").read()
        except (UnicodeDecodeError, OSError):
            continue

    for match_string in manager["matchStrings"]:
        expression = to_python_regex(match_string)
        if not any(expression.search(text) for text in contents.values()):
            print(f"No matched file contains a string for: {label}")
            print(f"  pattern: {match_string}")
            status = 1

if status == 0:
    print("Every Renovate custom manager matches a file and a version string.")

HELD_NAMES = [
    "longhorn",
    "docker.io/longhornio/longhorn-manager",
    "docker.io/longhornio/longhorn-ui",
    "docker.io/longhornio/csi-attacher",
    "docker.io/longhornio/csi-provisioner",
    "docker.io/longhornio/csi-node-driver-registrar",
    "docker.io/longhornio/csi-resizer",
    "docker.io/longhornio/csi-snapshotter",
    "docker.io/longhornio/livenessprobe",
    "cloudnative-pg",
    "plugin-barman-cloud",
    "ghcr.io/cloudnative-pg/cloudnative-pg",
    "ghcr.io/cloudnative-pg/plugin-barman-cloud",
    "ghcr.io/cloudnative-pg/plugin-barman-cloud-sidecar",
    "ghcr.io/cloudnative-pg/postgresql",
    "kube-prometheus-stack",
    "prometheus-operator-crds",
    "quay.io/prometheus-operator/prometheus-operator",
    "quay.io/prometheus-operator/prometheus-config-reloader",
    "quay.io/prometheus/prometheus",
    "quay.io/prometheus/alertmanager",
    "quay.io/prometheus/node-exporter",
    "registry.k8s.io/kube-state-metrics/kube-state-metrics",
    "quay.io/kiwigrid/k8s-sidecar",
    "ghcr.io/jkroepke/kube-webhook-certgen",
    "docker.io/library/busybox",
    "cert-manager",
    "quay.io/jetstack/cert-manager-controller",
    "quay.io/jetstack/cert-manager-webhook",
    "quay.io/jetstack/cert-manager-cainjector",
    "quay.io/jetstack/cert-manager-acmesolver",
    "quay.io/jetstack/cert-manager-startupapicheck",
    "traefik",
    "traefik-crds",
    "docker.io/traefik",
    "metallb",
    "quay.io/metallb/controller",
    "quay.io/metallb/speaker",
    "quay.io/metallb/frr-k8s",
    "quay.io/frrouting/frr",
    "kyverno",
    "reg.kyverno.io/kyverno/kyverno",
    "reg.kyverno.io/kyverno/kyvernopre",
    "reg.kyverno.io/kyverno/background-controller",
    "reg.kyverno.io/kyverno/cleanup-controller",
    "reg.kyverno.io/kyverno/reports-controller",
    "reg.kyverno.io/kyverno/kyverno-cli",
    "ghcr.io/kyverno/readiness-checker",
    "flux-operator",
    "ghcr.io/controlplaneio-fluxcd/flux-operator",
    "fluxcd/flux2",
    "ghcr.io/pocket-id/pocket-id",
    "oauth2-proxy",
    "quay.io/oauth2-proxy/oauth2-proxy",
    "loki",
    "tempo",
    "alloy",
    "docker.io/grafana/loki",
    "docker.io/grafana/tempo",
    "docker.io/grafana/alloy",
    "flagger",
    "ghcr.io/fluxcd/flagger",
    "python",
    "ghcr.io/paperless-ngx/paperless-ngx",
    "docker.io/icereed/paperless-gpt",
    "ghcr.io/berriai/litellm",
    "open-webui",
    "ghcr.io/open-webui/open-webui",
    "docker.io/binwiederhier/ntfy",
    "docker.io/vaultwarden/server",
    "ollama",
    "docker.io/ollama/ollama",
    "cloudflare/cloudflared",
    "zot",
    "ghcr.io/project-zot/zot",
]
HELD_UPDATE_TYPES = {"minor", "patch", "digest"}
TAG_OR_DIGEST = re.compile(r"(?::[^:/@]+)?(?:@sha256:[0-9a-f]+)?$")


def repository_names():
    names = {manager.get("depNameTemplate") for manager in config.get("customManagers", [])}
    for path in (p for p in paths if re.search(r"\.ya?ml$", p)):
        registry = None
        for line in open(path, encoding="utf-8"):
            names.update(re.findall(r"depName=(\S+)", line))
            field = re.match(r"\s*-?\s*(chart|registry|repository|image):\s*[\"']?([^\"'\s#]+)", line)
            key, value = field.groups() if field else (None, None)
            if key == "chart":
                names.add(value)
            elif key == "repository":
                names.add(f"{registry}/{value}" if registry else value)
            elif key == "image":
                names.add(TAG_OR_DIGEST.sub("", value))
            registry = value if key == "registry" else None
    return names


def matches(pattern, name):
    if re.fullmatch(r"/.*/[a-z]*", pattern):
        return re.search(to_python_regex(strip_delimiters(pattern)), name) is not None
    return fnmatch.fnmatchcase(name, pattern)


def holds(rule, name):
    if rule.get("automerge") is not False or "matchFileNames" in rule:
        return False
    if not HELD_UPDATE_TYPES <= set(rule.get("matchUpdateTypes", HELD_UPDATE_TYPES)):
        return False
    patterns = rule.get("matchPackageNames", []) + rule.get("matchDepNames", [])
    return any(matches(p, name) for p in patterns)


present = repository_names()
for name in HELD_NAMES:
    if name not in present:
        print(f"Held dependency {name} appears nowhere in the repository")
        status = 1
    elif not any(holds(rule, name) for rule in config.get("packageRules", [])):
        print(f"No packageRule holds minor, patch and digest updates of {name} for review")
        status = 1

if status == 0:
    print("Every held dependency exists and matches a hold rule.")

sys.exit(status)
PY
