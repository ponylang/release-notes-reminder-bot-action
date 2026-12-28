IMAGE := ghcr.io/ponylang/release-notes-reminder-bot-action
NIGHTLY_IMAGE := ghcr.io/ponylang/nightly/release-notes-reminder-bot-action
tag ?= $(shell cat VERSION)
DOCKER_BUILD_ARGS ?=

all: build

build:
	docker build --pull $(DOCKER_BUILD_ARGS) -t "$(IMAGE):$(tag)" .

test-image:
	docker build --pull $(DOCKER_BUILD_ARGS) --target test .

push: build
	docker tag "$(IMAGE):$(tag)" "$(IMAGE):latest"
	docker push "$(IMAGE):$(tag)"
	docker push "$(IMAGE):latest"

push-nightly: nightly_tag := $(shell date -u +%Y%m%d)
push-nightly:
	$(MAKE) build IMAGE="$(NIGHTLY_IMAGE)" tag="$(nightly_tag)"
	docker push "$(NIGHTLY_IMAGE):$(nightly_tag)"

binary:
	corral run -- ponyc -Dlibressl -o build reminder

test:
	corral fetch
	corral run -- ponyc --debug -Dlibressl -Dreminder_tests -o build/test reminder
	build/test/reminder --sequential

lint:
	corral fetch
	corral run -- pony-lint reminder

.PHONY: all build push push-nightly binary test lint test-image
