#!/usr/bin/env python3
"""Save coordinates from the current location, and optionally set the timezone.

The timezone always comes from an IP lookup. Coordinates come from the same
lookup or, with --wifi, from beaconDB using nearby Wi-Fi networks.
"""

import argparse
import json
import re
import subprocess
import sys
import urllib.request
from pathlib import Path

BEACONDB = "https://api.beacondb.net/v1/geolocate"


def fetch(url, body=None):
    data = json.dumps(body).encode() if body is not None else None
    # Some services reject Python's default User-Agent.
    request = urllib.request.Request(
        url, data=data, headers={"User-Agent": "geolocate"}
    )
    if data:
        request.add_header("Content-Type", "application/json")
    with urllib.request.urlopen(request, timeout=15) as response:
        return json.load(response)


def wifi_networks():
    out = subprocess.run(
        [
            "nmcli",
            "-t",
            "-f",
            "SSID,BSSID,SIGNAL",
            "device",
            "wifi",
            "list",
            "--rescan",
            "no",
        ],
        capture_output=True,
        text=True,
        check=True,
    ).stdout
    networks = []
    for line in out.splitlines():
        fields = [f.replace("\\:", ":") for f in re.split(r"(?<!\\):", line)]
        if len(fields) != 3 or not fields[2].isdigit():
            continue
        ssid, bssid, signal = fields
        # Networks ending in _nomap opt out of location services.
        if ssid.endswith("_nomap"):
            continue
        # nmcli reports signal quality as a percentage; approximate dBm.
        networks.append({"macAddress": bssid, "signalStrength": int(signal) // 2 - 100})
    return networks


def wifi_coordinates():
    networks = wifi_networks()
    if len(networks) < 2:
        raise ValueError("fewer than two Wi-Fi networks visible")
    location = fetch(BEACONDB, {"wifiAccessPoints": networks})["location"]
    return location["lat"], location["lng"]


def set_timezone(timezone):
    current = subprocess.run(
        ["timedatectl", "show", "--property=Timezone", "--value"],
        capture_output=True,
        text=True,
        check=True,
    ).stdout.strip()
    if timezone != current:
        subprocess.run(["timedatectl", "set-timezone", timezone], check=True)
        print(f"Timezone set to {timezone}")


def save(path, latitude, longitude):
    # One decimal place is about 10 km: enough for sunset times, and it
    # keeps small lookup differences from counting as a move.
    content = f"LATITUDE={latitude:.1f}\nLONGITUDE={longitude:.1f}\n"
    if path.exists() and path.read_text() == content:
        return
    temp = path.with_name(path.name + ".tmp")
    temp.write_text(content)
    temp.chmod(0o644)
    temp.replace(path)
    print(f"Location set to {latitude:.1f}, {longitude:.1f}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "ip_url", help="IP lookup returning latitude, longitude and time_zone"
    )
    parser.add_argument("location_file", type=Path)
    parser.add_argument(
        "--timezone", action="store_true", help="set the timezone from the IP lookup"
    )
    parser.add_argument(
        "--wifi", action="store_true", help="use Wi-Fi networks for coordinates"
    )
    args = parser.parse_args()

    ip = fetch(args.ip_url)
    latitude, longitude = ip["latitude"], ip["longitude"]
    if args.wifi:
        try:
            latitude, longitude = wifi_coordinates()
        except (OSError, subprocess.CalledProcessError, KeyError, ValueError) as error:
            print(
                f"Wi-Fi lookup failed, using IP coordinates: {error}", file=sys.stderr
            )

    if args.timezone:
        set_timezone(ip["time_zone"])
    save(args.location_file, latitude, longitude)


if __name__ == "__main__":
    main()
