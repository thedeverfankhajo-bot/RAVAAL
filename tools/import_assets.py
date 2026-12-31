#!/usr/bin/env python3
"""Download and verify the licensed binary assets for RAVAAL."""

from __future__ import annotations

import hashlib
import json
import re
import sys
import time
from pathlib import Path
from typing import Any
from urllib.parse import urljoin

import requests

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets"
VEHICLES = ASSETS / "vehicles"
NPC_MODELS = ASSETS / "npc" / "models"
CITY = ASSETS / "city"
MANIFEST = ASSETS / "asset_manifest.json"

MINT_CARS = [
    "realistic-modern-car",
    "red-sports-car",
    "silver-sedan-car",
    "black-sports-car",
    "black-and-white-police-car",
    "gt-race-car",
    "black-sedan-car",
    "blue-sports-car",
    "1990s-family-sedan",
    "supercar",
    "black-suv",
    "blue-sedan-car",
    "electric-hypercar",
    "formula-race-car",
    "jdm-tuner-sports-car",
    "2000s-sport-compact-car",
    "police-suv",
    "cyberpunk-sports-car",
    "blue-hatchback-car",
    "beige-sedan-car",
    "beige-hatchback-car",
    "black-luxury-car",
    "european-police-car",
    "silver-sports-car",
    "1990s-supercar",
    "track-only-hypercar",
    "1960s-fastback-coupe",
    "realistic-car",
    "gold-sports-car",
    "rusty-abandoned-car",
    "1960s-italian-sports-car",
    "gray-sports-car",
    "1980s-wedge-sports-car",
    "wrecked-car",
    "1920s-roadster-car",
    "electric-car",
    "yellow-sports-car",
    "1950s-european-sports-car",
    "gullwing-door-supercar",
    "green-sedan-car",
    "white-sports-car",
    "drift-car",
    "police-car",
    "burgundy-coupe-car",
    "vintage-car",
]

KENNEY_VEHICLES = {
    "ambulance": "ambulance.glb",
    "delivery-van": "delivery.glb",
    "fire-truck": "firetruck.glb",
    "garbage-truck": "garbage-truck.glb",
    "flatbed-truck": "truck-flat.glb",
}

NPC_REPOSITORY = "https://api.github.com/repos/kayquer/low-poly-characters-rigged-animated/contents/models?ref=main"
KENNEY_RAW_ROOT = "https://raw.githubusercontent.com/Hidencod/tge-assets/main/packs/car-kit/"
OSM_BBOX = (32.6350, 51.6560, 32.6800, 51.7050)
OSM_ENDPOINTS = [
    "https://overpass-api.de/api/interpreter",
    "https://overpass.kumi.systems/api/interpreter",
    "https://overpass.private.coffee/api/interpreter",
]

SESSION = requests.Session()
SESSION.headers.update({
    "User-Agent": "RAVAAL-Isfahan-Asset-Importer/1.0",
    "Accept": "application/json, text/html, application/octet-stream, */*",
})


def request_bytes(url: str, *, timeout: int = 120, attempts: int = 4) -> bytes:
    last_error: Exception | None = None
    for attempt in range(attempts):
        try:
            response = SESSION.get(url, timeout=timeout)
            response.raise_for_status()
            return response.content
        except requests.RequestException as exc:
            last_error = exc
            if attempt + 1 < attempts:
                time.sleep(min(8 * (attempt + 1), 25))
    raise RuntimeError(f"Download failed after {attempts} attempts: {url}: {last_error}")


def write_verified_glb(url: str, destination: Path) -> dict[str, Any]:
    payload = request_bytes(url)
    if len(payload) < 20 or payload[:4] != b"glTF":
        raise RuntimeError(f"Downloaded content is not a binary GLB file: {url}")
    destination.parent.mkdir(parents=True, exist_ok=True)
    destination.write_bytes(payload)
    return {
        "file": destination.relative_to(ROOT).as_posix(),
        "bytes": len(payload),
        "sha256": hashlib.sha256(payload).hexdigest(),
        "source_url": url,
        "format": "glb",
    }


def find_mint_asset_url(page: str, page_url: str) -> str:
    page = page.replace("\\/", "/").replace("\\u0026", "&")
    patterns = [
        r"https://cdn\.mint\.gg/owned-artifacts/[A-Za-z0-9_-]+",
        r"//cdn\.mint\.gg/owned-artifacts/[A-Za-z0-9_-]+",
    ]
    for pattern in patterns:
        matches = re.findall(pattern, page)
        if matches:
            value = matches[0]
            return "https:" + value if value.startswith("//") else value
    raise RuntimeError(f"No downloadable GLB artifact URL found on Mint page: {page_url}")


def download_mint_vehicle(slug: str) -> dict[str, Any]:
    page_url = f"https://mint.gg/free-3d-models/{slug}?download=glb"
    page = request_bytes(page_url, timeout=90).decode("utf-8", errors="replace")
    asset_url = find_mint_asset_url(page, page_url)
    return write_verified_glb(asset_url, VEHICLES / f"{slug}.glb")


def download_kenney_vehicle(name: str, filename: str) -> dict[str, Any]:
    url = urljoin(KENNEY_RAW_ROOT, filename)
    return write_verified_glb(url, VEHICLES / f"kenney-{name}.glb")


def download_npc_models() -> list[dict[str, Any]]:
    listing = json.loads(request_bytes(NPC_REPOSITORY, timeout=90))
    glb_entries = [
        item for item in listing
        if item.get("type") == "file" and str(item.get("name", "")).lower().endswith(".glb")
    ]
    glb_entries.sort(key=lambda entry: entry["name"])
    if len(glb_entries) < 55:
        raise RuntimeError(f"Expected at least 55 rigged NPC GLBs, found {len(glb_entries)}")
    imported: list[dict[str, Any]] = []
    for entry in glb_entries[:55]:
        raw_url = entry.get("download_url")
        if not raw_url:
            raise RuntimeError(f"Missing raw download URL for NPC model {entry['name']}")
        imported.append(write_verified_glb(raw_url, NPC_MODELS / entry["name"]))
    return imported


def download_osm_city() -> dict[str, Any]:
    south, west, north, east = OSM_BBOX
    bbox = f"{south},{west},{north},{east}"
    query = (
        "[out:json][timeout:180];("
        f'way["building"]({bbox});'
        f'way["highway"]({bbox});'
        f'way["leisure"]({bbox});'
        f'way["waterway"]({bbox});'
        f'way["natural"]({bbox});'
        f'way["landuse"]({bbox});'
        ");out geom;"
    )
    last_error: Exception | None = None
    response_data: dict[str, Any] | None = None
    for endpoint in OSM_ENDPOINTS:
        try:
            response = SESSION.post(
                endpoint,
                data={"data": query},
                timeout=(30, 240),
                headers={"Content-Type": "application/x-www-form-urlencoded"},
            )
            response.raise_for_status()
            response_data = response.json()
            break
        except (requests.RequestException, ValueError) as exc:
            last_error = exc
            time.sleep(5)
    if response_data is None:
        raise RuntimeError(f"All Overpass endpoints failed: {last_error}")

    elements = response_data.get("elements", [])
    buildings = sum(1 for item in elements if "building" in item.get("tags", {}))
    roads = sum(1 for item in elements if "highway" in item.get("tags", {}))
    if buildings < 150 or roads < 100:
        raise RuntimeError(f"OSM extract looks incomplete: {buildings} buildings, {roads} roads.")

    CITY.mkdir(parents=True, exist_ok=True)
    target = CITY / "isfahan_center_osm.json"
    target.write_text(json.dumps(response_data, ensure_ascii=False), encoding="utf-8")
    return {
        "file": target.relative_to(ROOT).as_posix(),
        "elements": len(elements),
        "building_ways": buildings,
        "road_ways": roads,
        "bbox": bbox,
        "source": "OpenStreetMap contributors / Overpass API",
        "license": "ODbL-1.0",
    }


def main() -> int:
    VEHICLES.mkdir(parents=True, exist_ok=True)
    NPC_MODELS.mkdir(parents=True, exist_ok=True)

    print(f"Downloading {len(MINT_CARS)} Mint CC0 vehicle models...")
    vehicles = [download_mint_vehicle(slug) for slug in MINT_CARS]

    print("Downloading five Kenney CC0 utility vehicles...")
    vehicles.extend(
        download_kenney_vehicle(name, filename)
        for name, filename in KENNEY_VEHICLES.items()
    )
    if len(vehicles) != 50:
        raise RuntimeError(f"Expected exactly 50 vehicle models; obtained {len(vehicles)}")

    print("Downloading the CC0 rigged NPC collection...")
    npcs = download_npc_models()

    print("Downloading mapped road and building geometry for central Isfahan...")
    osm = download_osm_city()

    manifest = {
        "project": "RAVAAL - Isfahan",
        "generated_utc": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
        "vehicle_count": len(vehicles),
        "npc_model_count": len(npcs),
        "vehicle_license": "CC0-1.0",
        "npc_license": "CC0-1.0",
        "osm_license": "ODbL-1.0",
        "vehicles": vehicles,
        "npc_models": npcs,
        "city": osm,
    }
    ASSETS.mkdir(parents=True, exist_ok=True)
    MANIFEST.write_text(json.dumps(manifest, ensure_ascii=False, indent=2), encoding="utf-8")
    print(
        f"Validated: {len(vehicles)} vehicles, {len(npcs)} NPC models, "
        f"{osm['building_ways']} mapped buildings, {osm['road_ways']} mapped roads."
    )
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except Exception as exc:
        print(f"ASSET IMPORT FAILED: {exc}", file=sys.stderr)
        raise SystemExit(1)
