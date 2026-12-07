#!/usr/bin/env python3
import argparse
from contextlib import suppress
import fcntl
from functools import reduce
import json
from operator import xor
import os
from pathlib import Path
import subprocess
import sys
from time import monotonic, sleep


GET_VCP = 0x01
SET_VCP = 0x03
BRIGHTNESS = 0x10
STEP = 5
STATUS_MAX_AGE = 5
WAYBAR_SIGNAL = 10
CONTROL_ERRORS = (OSError, RuntimeError, subprocess.SubprocessError)
READ_ERRORS = (RuntimeError, subprocess.SubprocessError)


def transfer(bus, *messages):
    result = subprocess.run(
        ["i2ctransfer", "-y", bus.removeprefix("i2c-"), *messages],
        capture_output=True, text=True, check=True, timeout=2,
    )
    return bytes(int(word, 16) for word in result.stdout.split())


def request(bus, *payload):
    packet = [0x51, 0x80 | len(payload), *payload]
    packet.append(reduce(xor, packet, 0x6E))
    transfer(bus, f"w{len(packet)}@0x37", *map(hex, packet))
    sleep(0.1)


def retry_read(reader, bus):
    for attempt in range(3):
        try:
            return reader(bus)
        except READ_ERRORS:
            if attempt == 2:
                raise
            sleep(0.05)


def read_edid(bus):
    # Keep the EDID offset write and read in the same transaction.
    edid = transfer(bus, "w1@0x50", "0x00", "r128")
    if len(edid) != 128 or edid[:8] != bytes.fromhex("00 ff ff ff ff ff ff 00") or sum(edid) % 256:
        raise RuntimeError(f"Invalid EDID base block on {bus}")
    return edid


def read_brightness(bus):
    request(bus, GET_VCP, BRIGHTNESS)
    reply = transfer(bus, "r11@0x37")
    if (
        len(reply) != 11
        or reply[:5] != bytes((0x6E, 0x88, 0x02, 0x00, BRIGHTNESS))
        or reduce(xor, reply, 0x50)
    ):
        raise RuntimeError(f"Invalid DDC/CI brightness reply on {bus}")
    maximum = int.from_bytes(reply[6:8], "big")
    current = int.from_bytes(reply[8:10], "big")
    if not 0 <= current <= maximum or maximum == 0:
        raise RuntimeError(f"Invalid brightness range on {bus}")
    return current, maximum


def write_brightness(bus, value):
    request(bus, SET_VCP, BRIGHTNESS, *value.to_bytes(2, "big"))
    actual, _ = retry_read(read_brightness, bus)
    if actual != value:
        raise RuntimeError(f"{bus} reported brightness {actual} after setting {value}")


def active_external_outputs():
    outputs = {}
    for connector in Path("/sys/class/drm").glob("card*-*"):
        kind = connector.name.split("-")[1]
        if kind in {"eDP", "LVDS", "DSI", "Virtual", "Writeback"}:
            continue
        if (connector / "status").read_text().strip() != "connected":
            continue
        if (connector / "enabled").read_text().strip() != "enabled":
            continue
        outputs[connector] = (connector / "edid").read_bytes()[:128]
    return outputs


def external_brightness(outputs):
    pending = outputs.copy()
    buses = {
        (connector / "ddc").resolve().name
        for connector in outputs
        if (connector / "ddc").is_symlink()
    }

    # DisplayPort MST connectors can lack a DRM ddc link to their I²C bus.
    for adapter in Path("/sys/bus/i2c/devices").glob("i2c-[0-9]*"):
        if (adapter / "name").read_text().strip() == "DPMST":
            buses.add(adapter.name)

    monitors = {}
    for bus in sorted(buses):
        try:
            edid = retry_read(read_edid, bus)
            connector = next((path for path, expected in pending.items() if edid == expected), None)
            if connector is None:
                continue
            current, maximum = retry_read(read_brightness, bus)
            monitors[connector] = (bus, current, maximum)
        except READ_ERRORS:
            continue
        del pending[connector]
        if not pending:
            break
    return monitors


def adjust_brightness(outputs, direction):
    if not outputs:
        raise RuntimeError("No active external monitors")
    monitors = external_brightness(outputs)
    missing = sorted(connector.name for connector in outputs.keys() - monitors.keys())
    if missing:
        raise RuntimeError(f"Could not read DDC/CI brightness for {', '.join(missing)}")
    levels = [round(100 * current / maximum) for _, current, maximum in monitors.values()]
    target = min(100, max(levels) + STEP) if direction == "up" else max(0, min(levels) - STEP)

    attempted = []
    readings = {}
    try:
        for connector, (bus, current, maximum) in monitors.items():
            value = round(maximum * target / 100)
            if value != current:
                attempted.append((bus, current))
                write_brightness(bus, value)
            readings[connector.name] = round(100 * value / maximum)
    except CONTROL_ERRORS as error:
        failed_restorations = []
        for bus, original in reversed(attempted):
            try:
                write_brightness(bus, original)
            except CONTROL_ERRORS:
                failed_restorations.append(bus)
        if failed_restorations:
            raise RuntimeError(f"Could not restore brightness on {', '.join(failed_restorations)}") from error
        raise
    return target, readings


def save_status(cache, displays, readings):
    with suppress(OSError):
        cache.write_text(json.dumps({
            "displays": displays,
            "updated": monotonic(),
            "readings": readings,
        }))


def status_readings(cache, outputs, displays):
    if not outputs:
        return {}

    with suppress(OSError, ValueError, KeyError, TypeError):
        saved = json.loads(cache.read_text())
        if saved["displays"] == displays and monotonic() - saved["updated"] < STATUS_MAX_AGE:
            return saved["readings"]

    readings = {
        connector.name: round(100 * current / maximum)
        for connector, (_, current, maximum) in external_brightness(outputs).items()
    }
    save_status(cache, displays, readings)
    return readings


def waybar_status(readings):
    levels = sorted(readings.items())
    return json.dumps({
        "text": " / ".join(f"{value}%" for _, value in levels),
        "tooltip": "\n".join(f"{name.split('-', 1)[1]} brightness {value}%" for name, value in levels),
    })


def main():
    parser = argparse.ArgumentParser(description="Adjust or display external monitor brightness")
    parser.add_argument("action", choices=("up", "down", "status"))
    args = parser.parse_args()
    runtime = Path(os.environ.get("XDG_RUNTIME_DIR", f"/run/user/{os.getuid()}"))
    cache = runtime / "external-brightness.json"
    try:
        with (runtime / "external-brightness.lock").open("a") as lock:
            fcntl.flock(lock, fcntl.LOCK_EX)
            outputs = active_external_outputs()
            displays = {connector.name: edid.hex() for connector, edid in outputs.items()}
            if args.action == "status":
                print(waybar_status(status_readings(cache, outputs, displays)))
                return 0

            target, readings = adjust_brightness(outputs, args.action)
            save_status(cache, displays, readings)
    except CONTROL_ERRORS as error:
        if args.action == "status":
            print(waybar_status({}))
            return 0
        print(error, file=sys.stderr)
        with suppress(OSError, subprocess.SubprocessError):
            subprocess.run(["notify-send", "External monitor brightness", str(error)], timeout=2)
        return 1

    print(f"External monitor brightness is {target}%")
    with suppress(OSError, subprocess.SubprocessError):
        subprocess.run(["pkill", f"-RTMIN+{WAYBAR_SIGNAL}", "-x", "waybar"], timeout=2)
    return 0


if __name__ == "__main__":
    sys.exit(main())
