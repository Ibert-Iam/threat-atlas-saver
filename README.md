# Threat Atlas screensaver

The Threat Atlas SOC screensaver for Windows (`.scr` + MSI) and macOS (`.saver`), plus a Linux preview app (X11, not a lock screen), on public threat telemetry.

<p align="center"><img src="docs/images/screensaver-0.9.0.png" alt="Threat Atlas screensaver: world map with routes, receipt counters, top countries and the latest records" width="720"><br><sub>Screensaver 0.9.0 on macOS with live GreyNoise observations (30 December 2026): received records, not confirmed attacks. The source cards are optional; choose them in AtlasSOC Settings.</sub></p>

Split from [`Ibert-Iam/threat-atlas`](https://github.com/Ibert-Iam/threat-atlas) on 3 Dec 2026 (see `docs/REPO-SPLIT.md` there); history of these files is kept.

- **Releases and updates stay in `Ibert-Iam/threat-atlas`.** Installed savers only trust the signed feed and release URLs there. This repo builds and tests; the publisher attaches the artifacts to a `threat-atlas` release.
- **Core:** `threat-atlas-core` is a git dependency pinned to a commit of `Ibert-Iam/threat-atlas` (`crates/saver-windows/Cargo.toml`). The core embeds the saver version label from its own `version.json`, so `version.json` here must equal the pinned core's: `python3 scripts/check-core-version.py` (CI enforces it). To bump: update `rev`, run `cargo update -p threat-atlas-core`, then `python3 scripts/version.py --write`.
- **Build:** Windows `scripts/build-windows.ps1` then `scripts/build-msi.sh`; macOS `bash scripts/build-macos.sh [--universal]`; Linux `bash scripts/build-linux.sh` (on Linux).
- **Agent rules:** `AGENTS.md` in `Ibert-Iam/threat-atlas` applies here too.

License: MIT (`LICENSE`).
