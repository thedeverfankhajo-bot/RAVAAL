# RAVAAL — Isfahan 3D Mobile World

RAVAAL is being rebuilt as an Android-first, third-person 3D city experience centered on historic Isfahan. The flat world SVG map has been removed from the main branch.

## Isfahan city geometry and landmarks

The city fabric is generated from a focused OpenStreetMap extract around central Isfahan: real road geometry and building footprints are projected into local metric coordinates and extruded into colored 3D building forms. The main scene includes separately authored 3D architectural interpretations inspired by Naqsh-e Jahan Square: Imam Mosque, Sheikh Lotfollah Mosque, Ali Qapu Palace and the Qeysarieh Bazaar Gate. Their domes and decorative surfaces use custom procedural tile shaders and stone materials.

This is a mapped central district, not a full photogrammetry scan of every Isfahan neighborhood. The road and building geometry comes from OSM; the named monuments are project-authored models rather than scans of the protected monuments.

## Mobile gameplay systems

- Landscape Android target, ARM64 export preset and Godot Mobile renderer.
- Third-person character controller, virtual movement stick, touch camera, sprint and interaction controls.
- NPC crowd system that loads rigged GLB people, uses idle / walk / wave / gesture animations, and varies personality, mood, greetings and local conversational context.
- Persian dialogue with Android system text-to-speech. Each NPC gets a different pitch / rate profile and uses an installed Persian TTS voice when Android provides one. The number of distinct voice identities depends on the installed Android speech packages.
- A catalogue containing 50 CC0 vehicle GLB files. The runtime keeps a smaller traffic set active to stay within mobile memory and rendering limits.
- Local NPC dialogue AI is available offline. A private remote dialogue endpoint is optional; it must be a developer-controlled server that accepts a JSON body with npc_name, personality and message and returns a JSON reply field. Never embed a model-provider secret in the Android APK.

## Import the models and city data

The GitHub Actions workflow named “Import Isfahan city and 3D assets” downloads:
- 45 complete PBR vehicle models from Mint's CC0 collection.
- 5 additional CC0 utility / emergency vehicles from the Kenney Car Kit mirror.
- 55 rigged animated character GLB models from the CC0 crowd collection.
- A focused OpenStreetMap extract around central Isfahan.

The workflow validates GLB file signatures, counts, hashes, and the OSM response shape before committing generated data to main. Imported data is stored under assets/ and recorded in assets/asset_manifest.json. The model-import step must complete before all 3D vehicle and NPC models appear at runtime.

## Open in Godot

Use Godot 4.4 or newer:
1. Import project.godot in Godot Project Manager.
2. Install Android build templates and the Android SDK; configure the SDK path in Editor Settings.
3. Run the project on an Android device or emulator.
4. Export with the Android preset in export_presets.cfg.

An APK is not prebuilt by this repository update. Android signing keys, store credentials, target SDK choices and physical-device performance testing still need to be configured by the developer.

## Credits and licensing

See THIRD_PARTY_NOTICES.md for CC0 model sources and OpenStreetMap ODbL attribution requirements.
