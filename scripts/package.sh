#!/usr/bin/env bash
# Build Blood Rose release artifacts into dist/:
#   Linux tarball, Debian .deb, Fedora .rpm, Arch .pkg.tar.zst, PKGBUILD and
#   SHA256SUMS.
#
# Expects the binary at build/blood-rose (run `make build` first, or use
# `make package`). Requires dpkg-deb, rpmbuild, zstd, gzip, python3 and tar.
#
# Usage: VERSION=2.0.0 ./scripts/package.sh
set -euo pipefail
export LC_ALL=C

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION="${VERSION:-2.0.0}"
VERSION="${VERSION#v}"
if [ -z "$VERSION" ]; then
  echo "VERSION is empty" >&2
  exit 1
fi

BIN="${BIN:-$ROOT/build/blood-rose}"
if [ ! -x "$BIN" ]; then
  echo "missing binary $BIN (run 'make build' or 'make package')" >&2
  exit 1
fi

for tool in dpkg-deb rpmbuild zstd gzip python3 tar sha256sum; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    echo "missing packaging tool: $tool" >&2
    exit 1
  fi
done

DIST="${DIST:-$ROOT/dist}"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/blood-rose-package.XXXXXX")"
cleanup() {
  if [ "${KEEP_TMP:-0}" = "1" ]; then
    echo "Temporary files kept in $TMP"
  else
    rm -rf "$TMP"
  fi
}
trap cleanup EXIT

rm -rf "$DIST"
mkdir -p "$DIST" "$TMP"

DESCRIPTION="Attack/Defence CTF traffic analyzer written in Blood"
MAINTAINER="reneget <reneget@users.noreply.github.com>"
HOMEPAGE="https://github.com/reneget/blood-rose"

# ---------------------------------------------------------------------------
# Shared install tree
# ---------------------------------------------------------------------------
echo "==> staging Blood Rose $VERSION"
ARCHROOT="$TMP/archroot"
install -d "$ARCHROOT/usr/bin" \
  "$ARCHROOT/usr/lib/systemd/system" \
  "$ARCHROOT/usr/share/doc/blood-rose" \
  "$ARCHROOT/usr/share/man/man1"
install -m 0755 "$BIN" "$ARCHROOT/usr/bin/blood-rose"
install -m 0644 "$ROOT/packaging/systemd/blood-rose.service" \
  "$ARCHROOT/usr/lib/systemd/system/blood-rose.service"
install -m 0644 \
  "$ROOT/README.md" "$ROOT/README.ru.md" "$ROOT/LICENSE" "$ROOT/NOTICE" \
  "$ROOT/.env.example" \
  "$ARCHROOT/usr/share/doc/blood-rose/"
gzip -9nc "$ROOT/packaging/blood-rose.1" \
  > "$ARCHROOT/usr/share/man/man1/blood-rose.1.gz"
chmod 0644 "$ARCHROOT/usr/share/man/man1/blood-rose.1.gz"

# ---------------------------------------------------------------------------
# Linux tarball
# ---------------------------------------------------------------------------
echo "==> assembling Linux tarball"
TAR_NAME="blood-rose-${VERSION}-linux-x86_64"
TARROOT="$TMP/tar/$TAR_NAME"
install -d "$TARROOT"
install -m 0755 "$BIN" "$TARROOT/blood-rose"
install -m 0644 \
  "$ROOT/README.md" "$ROOT/README.ru.md" "$ROOT/LICENSE" "$ROOT/NOTICE" \
  "$ROOT/.env.example" "$TARROOT/"
cp -a "$ROOT/docs" "$ROOT/packaging" "$TARROOT/"
tar -C "$TMP/tar" --sort=name --owner=0 --group=0 --numeric-owner \
  -cf - "$TAR_NAME" | gzip -9n > "$DIST/${TAR_NAME}.tar.gz"

# ---------------------------------------------------------------------------
# Debian package
# ---------------------------------------------------------------------------
echo "==> assembling Debian package"
DEBROOT="$TMP/debroot"
cp -a "$ARCHROOT/." "$DEBROOT/"
install -d "$DEBROOT/DEBIAN"

cat > "$DEBROOT/DEBIAN/control" <<EOF
Package: blood-rose
Version: $VERSION
Section: net
Priority: optional
Architecture: amd64
Depends: libc6 (>= 2.34)
Maintainer: $MAINTAINER
Homepage: $HOMEPAGE
Description: Attack/Defence CTF traffic analyzer written in Blood
 Blood Rose turns packet captures into a searchable timeline of flows and
 decoded payloads, finds flags where they belong and exports replays for
 pwntools and python-requests. It is a single native binary with an embedded
 web UI and a JSON-file store.
EOF

cat > "$DEBROOT/usr/share/doc/blood-rose/copyright" <<EOF
Format: https://www.debian.org/doc/packaging-manuals/copyright-format/1.0/
Upstream-Name: Blood Rose
Source: $HOMEPAGE
Comment: Includes upstream Lotus/Tulip/flower attribution; see NOTICE.

Files: *
Copyright: Blood Rose contributors and upstream Lotus/Tulip/flower authors
License: GPL-3.0-only
 This program is free software: you can redistribute it and/or modify it
 under the terms of the GNU General Public License as published by the Free
 Software Foundation, version 3 of the License.
 .
 On Debian systems the full text of the GNU General Public License version 3
 is in /usr/share/common-licenses/GPL-3.
EOF

cat > "$DEBROOT/DEBIAN/postinst" <<'EOF'
#!/bin/sh
set -e
if [ "$1" = "configure" ] && [ -d /run/systemd/system ]; then
  systemctl daemon-reload >/dev/null 2>&1 || true
fi
exit 0
EOF

cat > "$DEBROOT/DEBIAN/prerm" <<'EOF'
#!/bin/sh
set -e
if [ "$1" = "remove" ] && [ -d /run/systemd/system ] && command -v systemctl >/dev/null 2>&1; then
  if systemctl is-enabled --quiet blood-rose.service 2>/dev/null; then
    systemctl disable --now blood-rose.service >/dev/null 2>&1 || true
  fi
fi
exit 0
EOF

cat > "$DEBROOT/DEBIAN/postrm" <<'EOF'
#!/bin/sh
set -e
if [ -d /run/systemd/system ]; then
  systemctl daemon-reload >/dev/null 2>&1 || true
fi
exit 0
EOF
chmod 0755 "$DEBROOT/DEBIAN/postinst" "$DEBROOT/DEBIAN/prerm" "$DEBROOT/DEBIAN/postrm"
dpkg-deb --root-owner-group --build "$DEBROOT" "$DIST/blood-rose_${VERSION}_amd64.deb" >/dev/null

# ---------------------------------------------------------------------------
# RPM package (Fedora / RHEL)
# ---------------------------------------------------------------------------
echo "==> assembling RPM package"
RPMROOT="$TMP/rpmroot"
cp -a "$ARCHROOT/." "$RPMROOT/"

mkdir -p "$TMP/rpmbuild/SPECS" "$TMP/rpmdb"
cat > "$TMP/rpmbuild/SPECS/blood-rose.spec" <<EOF
%global debug_package %{nil}
%global __os_install_post %{nil}
Name:           blood-rose
Version:        $VERSION
Release:        1
Summary:        $DESCRIPTION
License:        GPL-3.0-only
URL:            $HOMEPAGE
ExclusiveArch:  x86_64
Requires:       glibc >= 2.34
AutoReqProv:    no

%description
Blood Rose turns packet captures into a searchable timeline of flows and
decoded payloads, finds flags where they belong and exports replays for
pwntools and python-requests. It is a single native binary with an embedded
web UI and a JSON-file store.

%install
rm -rf %{buildroot}
mkdir -p %{buildroot}
cp -a %{blood_rose_rpmroot}/. %{buildroot}/

%post
if [ -d /run/systemd/system ]; then
  systemctl daemon-reload >/dev/null 2>&1 || :
fi

%preun
if [ "\$1" = "0" ] && [ -d /run/systemd/system ] && command -v systemctl >/dev/null 2>&1; then
  if systemctl is-enabled --quiet blood-rose.service 2>/dev/null; then
    systemctl disable --now blood-rose.service >/dev/null 2>&1 || :
  fi
fi

%postun
if [ -d /run/systemd/system ]; then
  systemctl daemon-reload >/dev/null 2>&1 || :
fi

%files
/usr/bin/blood-rose
/usr/lib/systemd/system/blood-rose.service
/usr/share/doc/blood-rose
/usr/share/man/man1/blood-rose.1.gz

%changelog
* $(date +"%a %b %d %Y") $MAINTAINER - $VERSION-1
- Release $VERSION
EOF

rpmbuild -bb --quiet \
  --define "_topdir $TMP/rpmbuild" \
  --define "_dbpath $TMP/rpmdb" \
  --define "blood_rose_rpmroot $RPMROOT" \
  "$TMP/rpmbuild/SPECS/blood-rose.spec"
install -m 0644 "$TMP/rpmbuild/RPMS/x86_64/blood-rose-${VERSION}-1.x86_64.rpm" \
  "$DIST/blood-rose-${VERSION}-1.x86_64.rpm"

# ---------------------------------------------------------------------------
# Arch Linux package (.pkg.tar.zst)
# ---------------------------------------------------------------------------
echo "==> assembling Arch Linux package"
BUILDDATE="$(date +%s)"
INSTALLED_SIZE="$(du -sb "$ARCHROOT" | cut -f1)"
cat > "$ARCHROOT/.PKGINFO" <<EOF
# Generated by blood-rose package.sh
pkgname = blood-rose
pkgbase = blood-rose
pkgver = $VERSION-1
pkgdesc = $DESCRIPTION
url = $HOMEPAGE
builddate = $BUILDDATE
packager = $MAINTAINER
size = $INSTALLED_SIZE
arch = x86_64
license = GPL-3.0-only
depend = glibc
provides = blood-rose
conflict = blood-rose
EOF

# Generate .MTREE as expected by pacman (gzip-compressed mtree v2 listing).
python3 - "$ARCHROOT" <<'PYEOF'
import gzip, hashlib, os, sys

root, = sys.argv[1:]
out = root + "/.MTREE"

def digest(path, algo):
    h = hashlib.new(algo)
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()

def esc(s):
    return s.replace("\\", "\\\\").replace(" ", "\\040").replace("#", "\\043")

entries = []
for dirpath, dirnames, filenames in os.walk(root):
    dirnames.sort()
    filenames.sort()
    rel_dir = os.path.relpath(dirpath, root)
    if rel_dir != ".":
        entries.append((rel_dir, os.stat(dirpath), "dir"))
    for name in filenames:
        rel = os.path.relpath(os.path.join(dirpath, name), root)
        if rel in (".MTREE", ".PKGINFO"):
            continue
        entries.append((rel, os.stat(os.path.join(dirpath, name)), "file"))
entries.sort(key=lambda e: e[0])

lines = ["#mtree", "/set type=file uid=0 gid=0 mode=644"]
for rel, st, kind in entries:
    path = os.path.join(root, rel)
    line = "./" + esc(rel) + f" time={int(st.st_mtime)}"
    if kind == "dir":
        line += f" mode={st.st_mode & 0o777:o} type=dir"
    else:
        line += (
            f" size={st.st_size} mode={st.st_mode & 0o777:o}"
            f" md5digest={digest(path, 'md5')}"
            f" sha256digest={digest(path, 'sha256')}"
        )
    lines.append(line)

with open(out, "wb") as raw:
    with gzip.GzipFile(filename="", mode="wb", fileobj=raw, mtime=0) as gz:
        gz.write(("\n".join(lines) + "\n").encode())
PYEOF

ARCH_NAME="blood-rose-${VERSION}-1-x86_64.pkg.tar.zst"
(
  cd "$ARCHROOT"
  tar --format=gnu --owner=0 --group=0 --numeric-owner \
    -cf - .PKGINFO .MTREE usr | zstd -q -T0 -19 -o "$DIST/$ARCH_NAME"
)

# PKGBUILD for rebuilding the Arch package from the release tarball with makepkg.
TAR_SHA256="$(sha256sum "$DIST/${TAR_NAME}.tar.gz" | cut -d' ' -f1)"
sed \
  -e "s|__VERSION__|$VERSION|g" \
  -e "s|__TAR_SHA256__|$TAR_SHA256|g" \
  "$ROOT/packaging/arch/PKGBUILD.in" > "$DIST/PKGBUILD"

# ---------------------------------------------------------------------------
# Checksums
# ---------------------------------------------------------------------------
echo "==> writing SHA256SUMS"
(
  cd "$DIST"
  sha256sum \
    "blood-rose_${VERSION}_amd64.deb" \
    "blood-rose-${VERSION}-1.x86_64.rpm" \
    "$ARCH_NAME" \
    "${TAR_NAME}.tar.gz" \
    PKGBUILD > SHA256SUMS
  sha256sum -c SHA256SUMS
)

echo "==> artifacts in $DIST"
ls -lh "$DIST"
