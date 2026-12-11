#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
python3 - <<'PY'
import hashlib
import json
from pathlib import Path
import re
import zipfile

root = Path.cwd()
version = json.loads((root / 'package.json').read_text())['version']
if not re.fullmatch(r'\d+\.\d+\.\d+', version):
    raise SystemExit('Expected a numeric major.minor.patch version')
output = root / 'dist'
output.mkdir(exist_ok=True)
archive = output / f'RDR2-ToD-{version}-web.zip'
files = ['index.html', 'styles.css', 'app.js', 'clock.js', 'sw.js',
         'manifest.webmanifest', 'icons/icon-192.png', 'icons/icon-512.png']
readme = '''RDR2 ToD — Chrome web app

Easiest installation: open https://dbrum.github.io/rdr2nightclock/ in Chrome
and choose Install app. No separate executable is required.

To run this package locally, extract it, open a terminal in this folder,
and run (requires Python 3):
    python3 -m http.server 8080 --bind 127.0.0.1
Then open http://127.0.0.1:8080 in Chrome. Do not double-click index.html.
Wait for Ready for offline use before disconnecting.

Self-host by serving these files over HTTPS. No build step is required.
Documentation: https://github.com/dbrum/rdr2nightclock/blob/main/docs/WEB.md
Source: https://github.com/dbrum/rdr2nightclock
Independent companion; not affiliated with Rockstar Games.
'''
with zipfile.ZipFile(archive, 'w', compression=zipfile.ZIP_DEFLATED) as bundle:
    for name in files + ['INSTALL.txt']:
        info = zipfile.ZipInfo(name, date_time=(2026, 1, 1, 0, 0, 0))
        info.compress_type = zipfile.ZIP_DEFLATED
        info.external_attr = 0o100644 << 16
        data = readme.encode() if name == 'INSTALL.txt' else (root / 'web' / name).read_bytes()
        bundle.writestr(info, data)
checksum = hashlib.sha256(archive.read_bytes()).hexdigest()
archive.with_suffix('.zip.sha256').write_text(f'{checksum}  {archive.name}\n')
print(archive)
PY
