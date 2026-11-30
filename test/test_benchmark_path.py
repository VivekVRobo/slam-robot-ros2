from math import isclose, pi
from pathlib import Path
import xml.etree.ElementTree as ET

import yaml


ROOT = Path(__file__).resolve().parents[1]


def _diff_drive_max_angular_acceleration():
    root = ET.parse(ROOT / "simulation/models/slam_robot/model.sdf").getroot()
    plugin = root.find(".//plugin[@name='gz::sim::systems::DiffDrive']")
    assert plugin is not None
    return float(plugin.findtext("max_angular_acceleration"))


def test_loop_square_turns_integrate_to_quarter_turns():
    profile = yaml.safe_load((ROOT / "config/benchmark_path.yaml").read_text())
    alpha = _diff_drive_max_angular_acceleration()

    turns = [segment for segment in profile["segments"] if segment["name"].startswith("turn_")]
    assert len(turns) == 4

    for segment in turns:
        omega = abs(float(segment["angular_z"]))
        duration = float(segment["duration_s"])
        ramp_time = omega / alpha

        # Each turn is entered from zero angular velocity and followed by a
        # zero-angular-velocity segment, so the acceleration-limited profile
        # contains one ramp-up, a constant-velocity section, and one ramp-down.
        integrated_angle = omega * (duration - ramp_time)
        assert isclose(integrated_angle, pi / 2, rel_tol=0.0, abs_tol=1e-7)
