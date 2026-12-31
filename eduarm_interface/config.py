"""Default settings of the 6 axes (temporary values, to be replaced by the real mechanics).

When the interface runs with ROS, eduarm_display overrides these values with
the parameters of eduarm_bringup/config/eduarm.yaml.
"""

AXES = [
    # ROS joint name, label shown on screen, min (deg), max (deg), max speed (deg/s)
    ("joint_1", "Base",      -170.0, 170.0, 45.0),
    ("joint_2", "Épaule",     -90.0,  90.0, 30.0),
    ("joint_3", "Coude",     -135.0, 135.0, 30.0),
    ("joint_4", "Poignet 1", -180.0, 180.0, 60.0),
    ("joint_5", "Poignet 2", -110.0, 110.0, 60.0),
    ("joint_6", "Poignet 3", -180.0, 180.0, 90.0),
]
