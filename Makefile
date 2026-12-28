IMAGE := ghcr.io/ponylang/release-notes-reminder-bot-action
tag ?= $(shell cat VERSION)
DOCKER_BUILD_ARGS ?=

all: build

build:
	docker build --pull $(DOCKER_BUILD_ARGS) -t "$(IMAGE):$(tag)" -t "$(IMAGE):latest" .

test-image:
	docker build --pull $(DOCKER_BUILD_ARGS) --target test .

push: build
	docker push "$(IMAGE):$(tag)"
	docker push "$(IMAGE):latest"

binary:
	corral run -- ponyc -Dlibressl -o build reminder

test:
	corral fetch
	corral run -- ponyc --debug -Dlibressl -Dreminder_tests -o build/test reminder
	build/test/reminder --sequential

lint:
	corral fetch
	corral run -- pony-lint reminder

.PHONY: all build push binary test lint test-image
