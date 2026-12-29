#!/usr/bin/env bash
# Add panel.maskfix to every Plasma panel in ~/.config/plasma-org.kde.plasma.desktop-appletsrc
# and restart plasmashell.
set -euo pipefail

CONF="${XDG_CONFIG_HOME:-$HOME/.config}/plasma-org.kde.plasma.desktop-appletsrc"
[ -f "$CONF" ] || { echo "No $CONF found" >&2; exit 1; }
cp "$CONF" "$CONF.panel-maskfix.bak"

python3 - "$CONF" <<'PY'
import re, sys
p = sys.argv[1]
s = open(p).read()
ids = [int(m) for m in re.findall(r'^\[Containments\]\[\d+\]\[Applets\]\[(\d+)\]', s, re.M)]
next_id = max(ids, default=0) + 1
conts = sorted({int(m) for m in re.findall(r'^\[Containments\]\[(\d+)\]', s, re.M)})
added = []
for c in conts:
    # Only panels (formfactor=3)
    block = re.search(rf'^\[Containments\]\[{c}\](.*?)(?=^\[Containments\]|\Z)', s, re.M | re.S)
    if not block or 'formfactor=3' not in block.group(1):
        continue
    if 'plugin=panel.maskfix' in block.group(1):
        continue
    s += f"\n[Containments][{c}][Applets][{next_id}]\nimmutability=1\nplugin=panel.maskfix\n"
    added.append((c, next_id))
    next_id += 1
# Append to AppletOrder of those containments
lines = s.splitlines(keepends=True)
for i, l in enumerate(lines):
    m = re.match(r'^AppletOrder=(.*)$', l.strip())
    if not m:
        continue
    for c, aid in added:
        if f"[Containments][{c}][Applets]" not in "".join(lines[:i])[-4000:]:
            continue
        order = [x for x in m.group(1).split(';') if x]
        if str(aid) not in order:
            order.append(str(aid))
            lines[i] = 'AppletOrder=' + ';'.join(order) + '\n'
open(p, 'w').write("".join(lines))
print("Added panel.maskfix to containments:", added)
PY

systemctl --user restart plasma-plasmashell.service
echo "Restarted plasmashell"
