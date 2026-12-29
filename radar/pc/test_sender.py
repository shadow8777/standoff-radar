#!/usr/bin/env python3
"""Fake phone: sends moving fake enemies to radar.py. No device needed."""

import json
import math
import socket
import time

sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
t0 = time.time()

while True:
    t = time.time() - t0
    local = {"x": 0.0, "y": 0.0, "z": 0.0, "yaw": math.radians(20 * math.sin(t * 0.3))}
    entities = []
    for i in range(5):
        angle = t * (0.2 + i * 0.07) + i * 1.3
        r = 15 + i * 12
        entities.append({
            "id": i + 1,
            "x": r * math.cos(angle),
            "y": r * math.sin(angle),
            "z": 0.0,
            "hp": 100 - i * 15,
            "team": 2 if i % 2 == 0 else 1,
            "name": f"Enemy{i + 1}",
        })
    pkt = {"type": "snapshot", "t": time.time(), "local": local, "entities": entities}
    sock.sendto(json.dumps(pkt).encode(), ("127.0.0.1", 7777))
    time.sleep(0.05)