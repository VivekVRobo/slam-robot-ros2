#!/usr/bin/env bash
set -euo pipefail

OUT=${1:-artifacts/environment.md}
mkdir -p "$(dirname "$OUT")"

sha=$(git rev-parse HEAD 2>/dev/null || echo unknown)
branch=$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo unknown)
dirty=no
if [[ -n "$(git status --porcelain 2>/dev/null)" ]]; then
  dirty=yes
fi
os=$(grep '^PRETTY_NAME=' /etc/os-release 2>/dev/null | cut -d= -f2- | tr -d '"' || uname -s)
kernel=$(uname -a)
cpu=$(awk -F: '/model name/{gsub(/^ +/,"",$2); print $2; exit}' /proc/cpuinfo 2>/dev/null || echo unknown)
ram=$(awk '/MemTotal/{printf "%.1f GiB", $2/1024/1024}' /proc/meminfo 2>/dev/null || echo unknown)
ros=${ROS_DISTRO:-unknown}
python_version=$(python3 --version 2>&1 || true)
gazebo_version=$(gz sim --versions 2>/dev/null | head -n 1 || gz sim --version 2>/dev/null | head -n 1 || echo unavailable)
wsl=no
if grep -qi microsoft /proc/version 2>/dev/null; then wsl=yes; fi

cat > "$OUT" <<EOF
# Simulation environment

- Git commit: $sha
- Git branch: $branch
- Git working tree: $dirty
- OS: $os
- Kernel: $kernel
- CPU: $cpu
- RAM: $ram
- ROS distribution: $ros
- Gazebo: $gazebo_version
- Python: $python_version
- WSL detected: $wsl

> This file records execution provenance only. It does not prove that the simulation launched successfully; pair it with runtime topics, artifacts, logs, and the simulation evidence manifest.
EOF

JSON_OUT="${OUT%.md}.json"
if [[ "$JSON_OUT" == "$OUT" ]]; then
  JSON_OUT="${OUT}.json"
fi

python3 - "$JSON_OUT" "$sha" "$branch" "$dirty" "$os" "$kernel" "$cpu" "$ram" "$ros" "$gazebo_version" "$python_version" "$wsl" <<'PY'
import json
import sys

(path, sha, branch, dirty, os_name, kernel, cpu, ram, ros, gazebo, python_version, wsl) = sys.argv[1:]
payload = {
    "git": {"commit_sha": sha, "branch": branch, "working_tree": dirty},
    "host": {"os": os_name, "kernel": kernel, "cpu": cpu, "ram": ram},
    "runtime": {
        "ros_distribution": ros,
        "gazebo_version": gazebo,
        "python_version": python_version,
        "wsl_detected": wsl == "yes",
    },
    "purpose": "execution provenance only; pair with runtime artifacts and the simulation evidence manifest",
}
with open(path, "w", encoding="utf-8") as handle:
    json.dump(payload, handle, indent=2, sort_keys=True)
    handle.write("\n")
PY

python3 -m json.tool "$JSON_OUT" >/dev/null
printf 'wrote %s and %s\n' "$OUT" "$JSON_OUT"
