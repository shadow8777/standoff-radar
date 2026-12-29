# Terminus Cloud Radar

Phone reads enemy positions with the Terminus kernel exploit, streams them
over Wi-Fi/USB, PC draws the radar. See `protocol.md` for the wire format.

## Layout

- `ios/RadarApp/` — phone side: `RadarReader` (kexploit + RemoteCall),
  `RadarServer` (UDP sender), `RadarConfig.h` (your game's offsets).
- `pc/radar.py` — radar overlay, stdlib only (Python 3 + tkinter).
- `pc/test_sender.py` — fake phone for testing the PC side.

## PC side (works right now)

```powershell
cd radar\pc
python test_sender.py          # terminal 1: fake phone
python radar.py                # terminal 2: radar window
```

## Phone side (needs a Mac + Xcode)

1. Create an iOS app target, add `ios/RadarApp/*` plus the Cyanide sources:
   `Cyanide/kexploit/`, `Cyanide/TaskRop/`, `Cyanide/terminus/` from
   `../Cyanide-terminus`.
2. Edit `RadarConfig.h`: game process name, entity-list offset, stride,
   position/hp/team offsets, and your PC's IP.
3. Run on an iPhone on iOS 27.0–27.2.1 (Terminus-supported model).
   `kexploit_opa334()` runs the exploit, `init_remote_call()` attaches to
   the game, the reader streams snapshots at 20 Hz.

## Next steps

- Find real offsets for your game (dump + disassemble, or scan).
- Add a world-map view (absolute coords) next to the relative radar.
- Binary protocol instead of JSON for lower latency.