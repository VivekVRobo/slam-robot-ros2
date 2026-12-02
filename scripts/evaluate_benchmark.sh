#!/usr/bin/env bash
set -euo pipefail
TRAJ=${1:-artifacts/trajectory.csv}
MAP=${2:-artifacts/map.pgm}
RESOURCE=${3:-artifacts/resource-profile.json}
OUTPUT_DIR=${ARTIFACTS_DIR:-$(dirname "$TRAJ")}
mkdir -p "$OUTPUT_DIR"
LOOP_RADIUS_M=$(python3 -c 'import yaml; print(yaml.safe_load(open("benchmarks/thresholds.yaml"))["loop_closure"]["revisit_radius_m"])')
LOOP_MIN_PATH_M=$(python3 -c 'import yaml; print(yaml.safe_load(open("benchmarks/thresholds.yaml"))["loop_closure"]["min_path_m"])')
python3 tools/trajectory_metrics.py "$TRAJ" --output "$OUTPUT_DIR/trajectory-metrics.json"
python3 tools/loop_closure_metrics.py "$TRAJ" --radius "$LOOP_RADIUS_M" --min-path "$LOOP_MIN_PATH_M" --output "$OUTPUT_DIR/loop-metrics.json"
if [[ -f "$MAP" ]]; then python3 tools/map_metrics.py "$MAP" --output "$OUTPUT_DIR/map-metrics.json"; fi
ARGS=(--trajectory "$OUTPUT_DIR/trajectory-metrics.json" --loop "$OUTPUT_DIR/loop-metrics.json" --output "$OUTPUT_DIR/benchmark-gate.json")
[[ -f "$OUTPUT_DIR/map-metrics.json" ]] && ARGS+=(--map "$OUTPUT_DIR/map-metrics.json")
[[ -f "$RESOURCE" ]] && ARGS+=(--resource "$RESOURCE")
python3 tools/benchmark_gate.py "${ARGS[@]}"
