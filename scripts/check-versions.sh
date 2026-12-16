#!/usr/bin/env bash
# Verify versions.env, the DSH bundle manifest, and the shipped tarball agree.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck source=scripts/lib/common.sh
. "$root/scripts/lib/common.sh"
load_versions
cd "$root"

python3 - "$root" <<'PY'
import glob, json, pathlib, sys
root = pathlib.Path(sys.argv[1])
expected = {
    "cua": __import__("os").environ["CUA_VERSION"],
    "bundle": __import__("os").environ["BUNDLE_VERSION"],
    "provider": __import__("os").environ["DSH_CUA_PROVIDER_VERSION"],
    "dsh": __import__("os").environ["DSH_VERSION"],
}
pkg = json.loads((root / "dsh-bundle/package.json").read_text())
assert pkg["version"] == expected["bundle"], (pkg["version"], expected["bundle"])
deps = pkg.get("dependencies", {})
provider = "@deepseek-ai/dsh-experimental-computer-use-cua-driver-mcp"
assert deps.get(provider) == expected["provider"], (deps.get(provider), expected["provider"])
for name in pkg.get("files", []):
    matches = glob.glob(str(root / "dsh-bundle" / name))
    assert matches, f"missing bundle file: {name}"
cordis = (root / "dsh-bundle/cordis.patch.yml").read_text()
assert "is_enabled_only" not in cordis, "bundle still uses the pre-#9624 A11Y override"
assert "org.a11y.Status" not in cordis, "bundle still uses the pre-#9624 gdbus IsEnabled workaround"
print("bundle manifest and cordis.patch.yml agree with versions.env")
PY

TGZ="dist/local-dsh-cua-driver-linux-${BUNDLE_VERSION}.tgz"
[ -f "$TGZ" ] || die "missing release tarball: $TGZ (run npm pack in dsh-bundle/)"
[ -f "${TGZ}.sha256" ] || die "missing checksum: ${TGZ}.sha256"
(cd dist && sha256sum -c "$(basename "${TGZ}.sha256")") || die "tarball checksum mismatch"
tar -tzf "$TGZ" | grep -q '^package/cordis.patch.yml$' || die "tarball does not contain cordis.patch.yml"
tar -tzf "$TGZ" | grep -q '^package/package.json$' || die "tarball does not contain package.json"

# Scripts must not hardcode the old Cua version/commit; docs may mention it as history.
if grep -rnE '0\.73\.7|fb3fb6b9a05ac64c9a3775e226814aab2718a0c9' scripts/build-portal-driver.sh scripts/install-portal-driver.sh scripts/install-ffmpeg-user.sh scripts/post-upgrade-check.sh kwin-helper/rebuild-kwin-helper.sh dsh-bundle/package.json 2>/dev/null; then
  die "a script still hardcodes the legacy Cua version/commit"
fi

echo "PASS: versions and release artifacts are consistent"
