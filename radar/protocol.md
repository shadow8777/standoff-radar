# Radar Protocol

Phone → PC over UDP/JSON, one snapshot packet per tick (~20 Hz).

```json
{
  "type": "snapshot",
  "t": 1234.567,
  "local": {"x": 12.0, "y": 34.0, "z": 0.0, "yaw": 1.57},
  "entities": [
    {"id": 1, "x": 20.0, "y": 40.0, "z": 0.0, "hp": 87, "team": 2, "name": "Enemy1"}
  ]
}
```

- `local.yaw` in radians, 0 = +X, counter-clockwise (game coords).
- `team` 0 = unknown, 1 = friendly, 2 = enemy.
- Coordinates are the game's world coordinates (meters-ish). The PC radar
  draws a relative view, so absolute origin does not matter.
- PC listens on UDP **7777** by default. Set `PC_IP` / `PC_PORT` in
  `ios/RadarApp/RadarConfig.h` to match.

Binary protocol can replace JSON later without changing the phone reader —
just change `RadarServer.m` and `pc/radar.py` together.