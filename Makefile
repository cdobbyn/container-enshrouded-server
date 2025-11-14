# Enshrouded Server Container Makefile

# Variables
REGISTRY ?= localhost
SERVER_IMAGE = $(REGISTRY)/enshrouded-server
PODMAN ?= podman
ENSHROUDED_APPID = 2278520

# Get Enshrouded version from steamcmd and set as variable
STEAMCMD_OUTPUT := $(shell $(PODMAN) run --rm steamcmd/steamcmd:latest \
	steamcmd +@sSteamCmdForcePlatformType windows +login anonymous +app_info_update 1 +app_info_print $(ENSHROUDED_APPID) +quit 2>&1)

ENSHROUDED_VERSION := $(shell echo '$(STEAMCMD_OUTPUT)' | \
	grep -A5 '"branches"' | grep -A3 '"public"' | grep '"buildid"' | \
	sed 's/.*"buildid"[[:space:]]*"\([^"]*\)".*/\1/' | head -1)

.PHONY: get-version
get-version:
	@echo "=== Raw steamcmd output ==="
	@echo '$(STEAMCMD_OUTPUT)'
	@echo "=== End raw output ==="
	@echo "Enshrouded server build ID: $(ENSHROUDED_VERSION)"

# Build server image with latest tag only
.PHONY: build-server
build-server: get-version
	@echo "Building enshrouded-server image..."
	$(PODMAN) build --platform linux/amd64 --compress --squash-all \
		$(if $(BUILDID),--build-arg ENSHROUDED_BUILDID=$(BUILDID)) \
		$(if $(PROTON_VERSION),--build-arg PROTON_VERSION=$(PROTON_VERSION)) \
		-t $(SERVER_IMAGE):latest \
		-f Containerfile \
		.

# Build server image
.PHONY: build
build: build-server
	@echo "Build complete!"
	@echo "Images built:"
	@echo "  $(SERVER_IMAGE):latest"
	@echo "  $(SERVER_IMAGE):$(if $(BUILDID),$(BUILDID),$(ENSHROUDED_VERSION))"

# Clean up images
.PHONY: clean
clean:
	@echo "Cleaning up images..."
	-$(PODMAN) rmi $(SERVER_IMAGE):latest
	-$(PODMAN) image prune -f

# Remove all versions of server image
.PHONY: clean-all
clean-all:
	@echo "Cleaning up all enshrouded images..."
	-$(PODMAN) images --format "table {{.Repository}}:{{.Tag}}" | grep enshrouded | xargs $(PODMAN) rmi
	-$(PODMAN) image prune -f

# List built images
.PHONY: list
list:
	@echo "Enshrouded container images:"
	@$(PODMAN) images --filter reference="$(REGISTRY)/enshrouded*" --format "table {{.Repository}}:{{.Tag}}\t{{.Size}}\t{{.Created}}"

# Run server container for testing
.PHONY: run
run:
	@echo "Running Enshrouded server container..."
	$(PODMAN) run -d --name enshrouded-server-test \
		-p 15636-15637:15636-15637/udp \
		-p 15636-15637:15636-15637/tcp \
		-p 27015:27015/udp \
		-v enshrouded-saves:/home/enshrouded/enshrouded/savegame \
		-e SERVER_NAME="Test Server" \
		-e SERVER_PASSWORD="testpass" \
		-e SERVER_SLOTS=16 \
		$(SERVER_IMAGE):latest
	@echo "Server started! Check logs with: make logs"

# Stop and remove test container
.PHONY: stop
stop:
	@echo "Stopping test container..."
	-$(PODMAN) stop enshrouded-server-test
	-$(PODMAN) rm enshrouded-server-test

# Show container logs
.PHONY: logs
logs:
	$(PODMAN) logs -f enshrouded-server-test

# Show container status
.PHONY: status
status:
	@$(PODMAN) ps -a --filter name=enshrouded-server-test --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"

# Push images to registry (requires REGISTRY to be set)
.PHONY: push
push: get-version
	@if [ "$(REGISTRY)" = "localhost" ]; then \
		echo "Error: Cannot push to localhost registry. Set REGISTRY variable."; \
		exit 1; \
	fi
	@echo "Pushing images to $(REGISTRY)..."
	$(PODMAN) push $(SERVER_IMAGE):latest
	$(PODMAN) push $(SERVER_IMAGE):$(ENSHROUDED_VERSION)

# Tag images for external registry
.PHONY: tag
tag: get-version
	@if [ "$(REGISTRY)" = "localhost" ]; then \
		echo "Error: REGISTRY must be set to external registry"; \
		exit 1; \
	fi
	@echo "Tagging images for $(REGISTRY)..."
	$(PODMAN) tag localhost/enshrouded-server:latest $(SERVER_IMAGE):latest
	$(PODMAN) tag localhost/enshrouded-server:$(ENSHROUDED_VERSION) $(SERVER_IMAGE):$(ENSHROUDED_VERSION)

# Development workflow - build and run
.PHONY: dev
dev: build run
	@echo "Development environment ready!"
	@echo "Server logs: make logs"
	@echo "Stop server: make stop"

# Show help
.PHONY: help
help:
	@echo "Enshrouded Server Container Makefile"
	@echo ""
	@echo "Targets:"
	@echo "  build          Build container image"
	@echo "  build-server   Build only the server image"
	@echo "  clean          Remove latest images"
	@echo "  clean-all      Remove all enshrouded images"
	@echo "  list           List built enshrouded images"
	@echo "  run            Run test server container"
	@echo "  stop           Stop and remove test container"
	@echo "  logs           Show container logs"
	@echo "  status         Show container status"
	@echo "  dev            Build and run for development"
	@echo "  tag            Tag images for external registry"
	@echo "  push           Push images to registry"
	@echo "  get-version    Get current Enshrouded build version"
	@echo "  help           Show this help message"
	@echo ""
	@echo "Variables:"
	@echo "  REGISTRY        Container registry (default: localhost)"
	@echo "  PODMAN          Podman binary path (default: podman)"
	@echo "  BUILDID         Specific Enshrouded build ID to download (optional)"
	@echo "  PROTON_VERSION  Specific Proton version to use (default: 9.0-4)"
	@echo ""
	@echo "Examples:"
	@echo "  make build                         # Build with localhost registry"
	@echo "  make build REGISTRY=ghcr.io/myorg  # Build for external registry"
	@echo "  make build BUILDID=12345678        # Build specific Enshrouded version"
	@echo "  make build PROTON_VERSION=9.0-3    # Build with specific Proton version"
	@echo "  make dev                           # Build and run test server"
	@echo "  make push REGISTRY=ghcr.io/myorg   # Push to external registry"

# Default target
.DEFAULT_GOAL := help
