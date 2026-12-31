SHELL := /bin/bash
BLOOD ?= blood
VERSION ?= 2.0.0
OUT ?= build/blood-rose
DIST_DIR := dist

.PHONY: build test check lint verify package clean run

build:
	@mkdir -p build
	$(BLOOD) build blood_rose.main -o $(OUT)

test:
	$(BLOOD) test libs/rose-core
	$(BLOOD) test apps/blood-rose

check:
	$(BLOOD) check libs/rose-core
	$(BLOOD) check apps/blood-rose

lint:
	$(BLOOD) lint libs/rose-core
	$(BLOOD) lint apps/blood-rose

verify: check lint test build

# Build release artifacts into dist/: Linux tarball, Debian .deb, Fedora .rpm,
# Arch .pkg.tar.zst, PKGBUILD and SHA256SUMS.
# Requires dpkg-deb, rpmbuild, zstd, gzip, python3 and tar.
package:
	BLOOD_CPU=generic $(MAKE) build
	VERSION="$(VERSION)" ./scripts/package.sh

run: build
	$(OUT) --port 8080

clean:
	rm -rf build $(DIST_DIR)
