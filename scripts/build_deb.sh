#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 2 ]]; then
  echo "Usage: $0 <version> <output.deb>" >&2
  exit 1
fi

VERSION="$1"
OUTPUT="$2"

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUNDLE="$REPO_ROOT/build/linux/x64/release/bundle"
TEMPLATE="$REPO_ROOT/linux/deb-template"
STAGING="$REPO_ROOT/build/deb"

if [[ ! -x "$BUNDLE/libreotp" ]]; then
  echo "Error: no Linux bundle at $BUNDLE - run 'flutter build linux' first" >&2
  exit 1
fi

rm -rf "$STAGING"
mkdir -p "$STAGING/DEBIAN" "$STAGING/opt/libreotp" "$STAGING/usr/bin"

# The bundle's data/ and lib/ must stay out of /usr/bin: other programs probe
# for siblings of their own executable there (software-properties-gtk treats
# /usr/bin/data as its UI directory and crashes on ours).
cp -r "$BUNDLE" "$STAGING/opt/libreotp/bundle"
cp -r "$TEMPLATE/usr/share" "$STAGING/usr/share"
ln -s /opt/libreotp/bundle/libreotp "$STAGING/usr/bin/libreotp"

cat > "$STAGING/DEBIAN/control" << EOF
Package: libreotp
Version: $VERSION
Architecture: amd64
Maintainer: Henri Cook <henri@henricook.com>
Description: LibreOTP - Desktop OTP code generator
 LibreOTP is a desktop OTP code generator that works with 2FAS exports.
Depends: libgtk-3-0, libsecret-1-0
EOF

chmod -R u=rwX,go=rX "$STAGING"

dpkg-deb --root-owner-group --build "$STAGING" "$OUTPUT"
