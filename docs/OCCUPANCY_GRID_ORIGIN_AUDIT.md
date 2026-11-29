# OccupancyGrid origin audit

This document records the producer/consumer audit requested by issue #16 using a fresh
Gazebo benchmark artifact from the repository's Engineering CI.

## Runtime artifact inspected

- Workflow: Gazebo Benchmark
- Run: #63
- Commit: `f0eb22d7bb02b7fcbbd9c6495623eada2a0d7b6c`
- Scenario: `gazebo_loop_square`
- Artifact run ID: `2026-11-21T03-24-15Z_gazebo_loop_square_f0eb22d7`
- ROS 2 distribution: Lyrical

The generated `runtime/map.yaml` contains:

```yaml
image: map.pgm
mode: trinary
resolution: 0.050
origin: [-0.560, -1.171, 0]
```

The generated map is 158 x 159 pixels at 0.05 m/pixel.

## Producer convention

The benchmark saves the `/map` OccupancyGrid through the ROS 2 map saver.
The recorded YAML therefore carries the map origin and resolution produced from
the OccupancyGrid metadata. The origin is the world pose of the lower-left
corner of cell (0, 0), not the centre of that cell.

For resolution `r` and origin `(ox, oy, yaw)`, the centre of cell
`(column, row)` is:

```text
local_x = (column + 0.5) * r
local_y = (row + 0.5) * r

world_x = ox + cos(yaw) * local_x - sin(yaw) * local_y
world_y = oy + sin(yaw) * local_x + cos(yaw) * local_y
```

For the inspected artifact, yaw is zero, so cell (0, 0) is centred at
(-0.535, -1.146) m.

## Consumer/evaluation audit

The benchmark evaluation path is:

```text
trajectory.csv
  -> tools/trajectory_metrics.py
  -> trajectory-metrics.json

map.pgm
  -> tools/map_metrics.py
  -> map-metrics.json

trajectory-metrics.json + loop-metrics.json + map-metrics.json
  -> tools/benchmark_gate.py
```

`tools/trajectory_metrics.py` consumes the recorded ground-truth and estimated
poses directly from `trajectory.csv`. It computes an SE(2) alignment between
the two pose sequences and then ATE/RPE in metres/radians. It does not convert
trajectory coordinates through map pixels or apply a half-cell offset.

`tools/map_metrics.py` consumes the PGM image only for occupancy-image
statistics. It does not feed map-pixel coordinates into ATE/RPE.

Therefore the audited producer/consumer path has **no map-pixel-to-world
conversion in the trajectory evaluation**. A half-cell correction is required
only for code that explicitly converts an OccupancyGrid cell index into a world
coordinate.

## Evidence boundary

This audit establishes the coordinate convention and the current software
evaluation path from an actual generated CI artifact. It does **not** claim
that the archived SLAM benchmark has been regenerated because of this change,
and it does not establish physical-robot accuracy.

The same convention is now implemented as a deterministic ROS-free contract in
`tools/occupancy_grid_origin.py` with regression coverage in
`test/test_occupancy_grid_origin.py`.
