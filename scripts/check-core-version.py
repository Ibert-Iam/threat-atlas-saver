"""Fail unless version.json here equals the version.json compiled into the pinned threat-atlas-core.

The core embeds the screensaver's version label from its own repository (Ibert-Iam/threat-atlas), so a
saver build is only consistent when the pinned core commit carries the same version.json.
"""
import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
meta = json.loads(subprocess.run(['cargo', 'metadata', '--format-version', '1', '--locked'],
                                 cwd=ROOT, check=True, capture_output=True, text=True).stdout)
core = next(p for p in meta['packages'] if p['name'] == 'threat-atlas-core')
core_version = Path(core['manifest_path']).parents[2] / 'version.json'
ours, theirs = (json.loads(p.read_text()) for p in (ROOT / 'version.json', core_version))
if ours != theirs:
    sys.exit(f'version.json differs from the pinned core ({core["source"]}):\n here: {ours}\n core: {theirs}')
print(f'version.json matches pinned core: {ours["version"]} build {ours["build"]}')
