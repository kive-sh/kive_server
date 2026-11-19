.DEFAULT_GOAL := build

IMAGE_REGISTRY ?= ghcr.io/kive-sh
IMAGE_VERSION ?= 1.0.0
PLATFORMS ?= linux/amd64
KIVE_SOURCE_IMAGE ?= ghcr.io/kive-sh/kive:latest

.PHONY: print build ci push

print:
	KIVE_SOURCE_IMAGE="$(KIVE_SOURCE_IMAGE)" \
	IMAGE_REGISTRY="$(IMAGE_REGISTRY)" \
	IMAGE_VERSION="$(IMAGE_VERSION)" \
	PLATFORMS="$(PLATFORMS)" \
	docker buildx bake kive-server --print

build:
	KIVE_SOURCE_IMAGE="$(KIVE_SOURCE_IMAGE)" \
	IMAGE_REGISTRY="$(IMAGE_REGISTRY)" \
	IMAGE_VERSION="$(IMAGE_VERSION)" \
	PLATFORMS="$(PLATFORMS)" \
	docker buildx bake kive-server --load

# Multi-arch bake without --load/--push (CI PR validation).
ci:
	KIVE_SOURCE_IMAGE="$(KIVE_SOURCE_IMAGE)" \
	IMAGE_REGISTRY="$(IMAGE_REGISTRY)" \
	IMAGE_VERSION="$(IMAGE_VERSION)" \
	PLATFORMS="$(PLATFORMS)" \
	docker buildx bake kive-server --set "*.output=type=cacheonly"

push:
	KIVE_SOURCE_IMAGE="$(KIVE_SOURCE_IMAGE)" \
	IMAGE_REGISTRY="$(IMAGE_REGISTRY)" \
	IMAGE_VERSION="$(IMAGE_VERSION)" \
	PLATFORMS="$(PLATFORMS)" \
	docker buildx bake kive-server --push