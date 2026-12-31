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

# Build a release tarball with the static Linux binary, docs and SHA256SUMS.
package: build
	@rm -rf $(DIST_DIR) && mkdir -p $(DIST_DIR)/stage/blood-rose-$(VERSION)
	@cp $(OUT) LICENSE NOTICE README.md README.ru.md $(DIST_DIR)/stage/blood-rose-$(VERSION)/
	@cp -r docs $(DIST_DIR)/stage/blood-rose-$(VERSION)/
	@tar -C $(DIST_DIR)/stage -czf $(DIST_DIR)/blood-rose-$(VERSION)-linux-x86_64.tar.gz blood-rose-$(VERSION)
	@cd $(DIST_DIR) && sha256sum blood-rose-$(VERSION)-linux-x86_64.tar.gz > SHA256SUMS
	@ls -lh $(DIST_DIR)/blood-rose-$(VERSION)-linux-x86_64.tar.gz $(DIST_DIR)/SHA256SUMS

run: build
	$(OUT) --port 8080

clean:
	rm -rf build $(DIST_DIR)
