#!/usr/bin/env python3
"""Runs the real WeatherManager against a local fake Open-Meteo server.

usage: weather_service_test.py [--python PY-with-PySide6]   (skips without PySide6)
"""
from __future__ import annotations

import argparse
import json
import os
import shutil
import subprocess
import sys
import tempfile
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import parse_qs, urlparse

HERE = Path(__file__).resolve().parent
PROJECT = HERE.parents[1]
REQUESTS: list[str] = []

HOURS = [f"2026-12-18T{h:02d}:00" for h in range(24)] + [f"2026-12-19T{h:02d}:00" for h in range(24)]
FORECAST = {
    "current": {"time": "2026-12-18T05:15", "temperature_2m": 27.5, "weather_code": 3, "is_day": 1,
                "relative_humidity_2m": 80, "apparent_temperature": 30, "wind_speed_10m": 9},
    "hourly": {"time": HOURS, "temperature_2m": [20.0 + i for i in range(48)],
               "precipitation_probability": [10] * 48, "weather_code": [1] * 48},
    "daily": {"time": ["2026-12-18", "2026-12-19", "2026-12-20"], "weather_code": [1, 2, 3],
              "temperature_2m_max": [31, 32, 33], "temperature_2m_min": [23, 24, 25],
              "sunrise": ["2026-12-18T05:50", "2026-12-19T05:50", "2026-12-20T05:51"],
              "sunset": ["2026-12-18T18:00", "2026-12-19T18:00", "2026-12-20T18:01"]},
}


class Handler(BaseHTTPRequestHandler):
    def log_message(self, *args):  # silence
        pass

    def reply(self, code: int, body: str):
        data = body.encode()
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        url = urlparse(self.path)
        query = parse_qs(url.query)
        REQUESTS.append(url.path + ("?name=" + query["name"][0] if "name" in query else ""))
        if url.path == "/geo":
            name = query.get("name", [""])[0]
            if name == "Broken":
                return self.reply(500, "{}")
            if name == "BadJson":
                return self.reply(200, "not json")
            if name == "Nowhere City":
                return self.reply(200, json.dumps({"generationtime_ms": 1}))
            if name == "Slowtown":
                time.sleep(0.6)
                return self.reply(200, json.dumps({"results": [
                    {"name": "Slowtown", "latitude": 1, "longitude": 1, "admin1": "Slow"}]}))
            return self.reply(200, json.dumps({"results": [
                {"name": name, "latitude": -6.2, "longitude": 106.8, "admin1": "Region"}]}))
        if url.path == "/forecast":
            lat = query.get("latitude", ["0"])[0]
            if lat == "7.0":   # never used; reserved
                return self.reply(500, "{}")
            data = dict(FORECAST)
            if "Partial" in "".join(REQUESTS[-2:]):
                data = {"current": FORECAST["current"]}
            return self.reply(200, json.dumps(data))
        self.reply(404, "{}")


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--python", default=os.environ.get("QTPY", sys.executable))
    args = parser.parse_args()

    if subprocess.run([args.python, "-c", "import PySide6.QtQuick"], capture_output=True).returncode != 0:
        print("SKIPPED: PySide6 not available.")
        return 0

    server = ThreadingHTTPServer(("127.0.0.1", 0), Handler)
    port = server.server_address[1]
    threading.Thread(target=server.serve_forever, daemon=True).start()

    work = Path(tempfile.mkdtemp(prefix="weather-test-"))
    try:
        (work / "project").symlink_to(PROJECT)
        (work / "Test.qml").write_text(
            (HERE / "WeatherService.qml.tmpl").read_text().replace("PORT", str(port)))
        proc = subprocess.run(
            [args.python, str(HERE / "qt_runner.py"), str(HERE / "stubs"), str(work / "Test.qml"), "60"],
            capture_output=True, text=True, timeout=120)
    finally:
        shutil.rmtree(work, ignore_errors=True)
        server.shutdown()

    steps = {}
    warnings = []
    for line in proc.stdout.splitlines():
        if "RESULT " in line:
            record = json.loads(line.split("RESULT ", 1)[1])
            steps[record["label"]] = record
        elif line.startswith(("W|", "C|", "E|", "F|")) and "[Weather]" not in line:
            warnings.append(line)

    problems = []

    def expect(step, **fields):
        record = steps.get(step)
        if record is None:
            problems.append(f"step '{step}' missing")
            return
        for key, want in fields.items():
            if record[key] != want:
                problems.append(f"{step}: {key} = {record[key]!r}, expected {want!r}")

    expect("initial", status="idle")
    expect("fetch-ok", status="ready", location="Testville, Region", hours=3, days=2, firstDay="Fri", temp=27.5)
    expect("fetch-ok", hasForecast=True)
    expect("refresh-fails-keeps-forecast", status="error", hasForecast=True, temp=27.5)
    expect("refresh-recovers", status="ready", hasForecast=True)
    expect("location-not-found", status="error", error="Location not found.", hasForecast=False)
    expect("initial", hasForecast=False)
    expect("geocode-http-500", status="error", error="Unable to find the location.")
    expect("invalid-json", status="error", error="Invalid weather response.")
    expect("forecast-incomplete", status="error", error="Weather data is incomplete.")
    expect("empty-location", status="error", error="Set a location in Settings > Weather.")
    expect("unit-change-invalidates", status="ready", location="Testville, Region")
    expect("stale-ignored", status="ready", location="Testville2, Region")

    geo_calls = [r for r in REQUESTS if r.startswith("/geo")]
    forecast_calls = [r for r in REQUESTS if r.startswith("/forecast")]
    # fetch-ok + force-refetch are the only two Testville fetches before the error cases;
    # "cached-no-refetch" must not add a request.
    # Then the failed refresh (to /geo-down) and the one that recovers.
    if geo_calls[:2] != ["/geo?name=Testville"] * 2 or not geo_calls[2].startswith("/geo-down"):
        problems.append(f"unexpected geocoding calls: {geo_calls}")
    if len(steps) != 13:
        problems.append(f"only {len(steps)}/13 steps reported")
    problems += [f"qt warning: {w[:160]}" for w in warnings]

    print(f"{'FAIL' if problems else 'ok  '} weather-service: {len(steps)}/13 steps, "
          f"{len(geo_calls)} geocoding and {len(forecast_calls)} forecast requests")
    for problem in problems:
        print("       -", problem)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
