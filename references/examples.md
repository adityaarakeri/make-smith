# Go service

Assume a single executable at ./cmd/service, a linkable main.version string and a dedicated bin/service output. Keep the fixed output and cleanup paths in sync. The help and color blocks also work independently with the header.

```makefile
# ==============================================================================
# Project Makefile
# ==============================================================================

SHELL := /usr/bin/env bash -eo pipefail
.DEFAULT_GOAL := help
THIS_MAKEFILE := $(lastword $(MAKEFILE_LIST))

# --- Variables ----------------------------------------------------------------
GO         := go
MAIN_PKG   := ./cmd/service
GIT_COMMIT := $(shell git rev-parse --short HEAD 2>/dev/null || echo "dev")
# -X main.version only because package main declares `var version string`
GO_LDFLAGS ?= -s -w -X main.version=$(GIT_COMMIT)

# --- Output Formatting --------------------------------------------------------
# Pass COLOR=1 to enable ANSI colors (respects NO_COLOR)
COLOR ?= 0
ifeq ($(origin NO_COLOR),undefined)
ifeq ($(COLOR),1)
  CYAN  := $(shell printf '\033[36m')
  GREEN := $(shell printf '\033[32m')
  RESET := $(shell printf '\033[0m')
endif
endif

# --- Build & Run --------------------------------------------------------------
.PHONY: build
build: ## Compile binary into the bin directory
	@test ! -L ./bin || { echo "Refusing symlinked bin" >&2; exit 1; }
	@printf "$(CYAN)→ Building service ($(GIT_COMMIT))...$(RESET)\n"
	@mkdir -p ./bin
	@test ! -L ./bin/service && test ! -d ./bin/service
	$(GO) build -ldflags="$(GO_LDFLAGS)" -o "./bin/service" "$(MAIN_PKG)"

.PHONY: run
run: ## Run the application locally
	@printf "$(GREEN)→ Running service...$(RESET)\n"
	$(GO) run "$(MAIN_PKG)"

# --- Quality & Dependencies ---------------------------------------------------
.PHONY: test
test: ## Run tests
	@printf "$(CYAN)→ Running tests...$(RESET)\n"
	$(GO) test ./...

.PHONY: test-race
test-race: ## Run tests with race detector (requires cgo)
	@printf "$(CYAN)→ Running tests with -race...$(RESET)\n"
	CGO_ENABLED=1 $(GO) test -race ./...

.PHONY: vet
vet: ## Run go vet static analysis
	@printf "$(CYAN)→ Vetting code...$(RESET)\n"
	$(GO) vet ./...

.PHONY: tidy
tidy: ## Clean up go.mod and go.sum
	@printf "$(CYAN)→ Tidying modules...$(RESET)\n"
	$(GO) mod tidy

# --- Utilities ----------------------------------------------------------------
.PHONY: clean
clean: ## Remove build artifacts
	@test ! -L ./bin || { echo "Refusing symlinked bin" >&2; exit 1; }
	@printf "$(CYAN)→ Cleaning ./bin/service...$(RESET)\n"
	rm -f ./bin/service

.PHONY: help
help: ## Show available targets
	@awk 'BEGIN {FS = ":.*##"; printf "\nUsage:\n  make $(CYAN)<target>$(RESET) [COLOR=1]\n\nTargets:\n"} \
		/^[a-zA-Z0-9_.\/-]+:.*##/ { printf "  $(CYAN)%-16s$(RESET) %s\n", $$1, $$2 }' $(THIS_MAKEFILE)
```
