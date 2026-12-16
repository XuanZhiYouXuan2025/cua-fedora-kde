#!/usr/bin/env bash
# Static checks that run on any Linux host (used by GitHub Actions).
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"

echo '=== bash syntax ==='
while IFS= read -r f; do bash -n "$f"; done < <(find scripts kwin-helper -name '*.sh' -type f | sort)
echo 'bash -n: ok'

echo '=== JSON validity ==='
python3 - <<'PY'
import json, pathlib
for p in ['dsh-bundle/package.json','dsh-bundle/locale/en.json','dsh-bundle/locale/zh.json','evidence/recording-build-manifest.json','evidence/recording-ffprobe.json']:
    json.loads(pathlib.Path(p).read_text(encoding='utf-8'))
print('json: ok')
PY

echo '=== version/artifact consistency ==='
bash scripts/check-versions.sh

echo '=== helper source/docs present ==='
test -f kwin-helper/upstream/kwin_target_helper.cpp
test -f kwin-helper/upstream/README.md
test -f kwin-helper/rebuild-kwin-helper.sh
echo 'PASS: static checks'
