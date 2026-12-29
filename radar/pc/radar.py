#!/usr/bin/env python3
"""Terminus cloud radar — PC side.

Listens on UDP 7777 for JSON snapshots from the iPhone reader and draws a
relative radar (you in the center, enemies rotated by your yaw).

Usage:
    python radar.py            # listen on 0.0.0.0:7777
    python radar.py 7777       # custom port
    python test_sender.py      # fake phone, for testing without a device
"""

import json
import math
import socket
import sys
import threading
import tkinter as tk

PORT = int(sys.argv[1]) if len(sys.argv) > 1 else 7777
RANGE_M = 100.0          # radar circle = this many meters
REFRESH_MS = 33          # ~30 fps redraw

latest = {"local": None, "entities": [], "t": 0.0}
lock = threading.Lock()


def listener():
    sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    sock.bind(("0.0.0.0", PORT))
    print(f"[radar] listening on UDP {PORT} — waiting for phone…")
    while True:
        data, _ = sock.recvfrom(65535)
        try:
            pkt = json.loads(data.decode())
        except (ValueError, UnicodeDecodeError):
            continue
        if pkt.get("type") != "snapshot":
            continue
        with lock:
            latest["local"] = pkt.get("local")
            latest["entities"] = pkt.get("entities", [])
            latest["t"] = pkt.get("t", 0.0)


def draw(canvas, size, center):
    canvas.delete("all")
    # rings + crosshair
    for frac, label in ((0.33, f"{RANGE_M * 0.33:.0f}m"),
                        (0.66, f"{RANGE_M * 0.66:.0f}m"),
                        (1.0, f"{RANGE_M:.0f}m")):
        r = frac * (size / 2 - 20)
        canvas.create_oval(center - r, center - r, center + r, center + r,
                           outline="#2a4a6a", width=1)
    canvas.create_line(center - size / 2 + 20, center, center + size / 2 - 20, center,
                       fill="#1d3550")
    canvas.create_line(center, center - size / 2 + 20, center, center + size / 2 - 20,
                       fill="#1d3550")

    with lock:
        local = latest["local"]
        entities = list(latest["entities"])
        stamp = latest["t"]

    if not local:
        canvas.create_text(center, center, text="waiting for phone…",
                           fill="#7fb3d5", font=("Consolas", 14))
        return

    yaw = math.radians(float(local.get("yaw", 0.0)) * 180 / math.pi) \
        if abs(float(local.get("yaw", 0.0))) > 6.28 else float(local.get("yaw", 0.0))
    # yaw is already radians in the protocol; keep as-is.
    yaw = float(local.get("yaw", 0.0))

    # local player marker (facing up)
    canvas.create_polygon(center, center - 14, center - 9, center + 10,
                          center + 9, center + 10, fill="#4fc3f7", outline="#e1f5fe")
    canvas.create_text(center, center + 30, text="YOU", fill="#4fc3f7",
                       font=("Consolas", 9, "bold"))

    for e in entities:
        dx = float(e.get("x", 0)) - float(local.get("x", 0))
        dy = float(e.get("y", 0)) - float(local.get("y", 0))
        dist = math.hypot(dx, dy)
        if dist > RANGE_M:
            continue
        # rotate by -yaw so "up" on screen = facing direction
        rx = dx * math.cos(-yaw) - dy * math.sin(-yaw)
        ry = dx * math.sin(-yaw) + dy * math.cos(-yaw)
        scale = (size / 2 - 20) / RANGE_M
        sx = center + rx * scale
        sy = center - ry * scale  # screen y is flipped
        team = int(e.get("team", 0))
        color = "#ff5252" if team == 2 else "#ffd740" if team == 0 else "#69f0ae"
        canvas.create_oval(sx - 8, sy - 8, sx + 8, sy + 8, fill=color,
                           outline="#ffffff", width=1)
        label = f"{e.get('name', '?')} {dist:.0f}m"
        hp = e.get("hp")
        if hp is not None:
            label += f"  HP {int(hp)}"
        canvas.create_text(sx, sy - 16, text=label, fill=color,
                           font=("Consolas", 8))

    canvas.create_text(12, 12, anchor="nw", fill="#7fb3d5",
                       font=("Consolas", 9),
                       text=f"entities: {len(entities)}   last packet t={stamp:.1f}")


def main():
    threading.Thread(target=listener, daemon=True).start()
    root = tk.Tk()
    root.title(f"Terminus Cloud Radar — UDP {PORT}")
    root.configure(bg="#0b1420")
    size = 640
    canvas = tk.Canvas(root, width=size, height=size, bg="#0b1420",
                       highlightthickness=0)
    canvas.pack()

    def loop():
        draw(canvas, size, size / 2)
        root.after(REFRESH_MS, loop)

    loop()
    root.mainloop()


if __name__ == "__main__":
    main()