SHELL := /bin/bash
BLOOD ?= blood
OUT ?= build/blood-rose

.PHONY: build test check lint verify run clean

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

verify: check lint test

run: build
	$(OUT) --port 8080

clean:
	rm -rf build
