---
name: make-smith
description: "Inspects local build tools (make, gmake, cmake, ninja) and repository structure to generate a clean, self-documenting, GNU Make 3.81-compatible Makefile (and CMakeLists.txt when appropriate). Use when the user wants make-based tasks for a project: initializing, creating, or modernizing a Makefile, adding build targets, a make help menu, or using make as a task runner."
---

# Make-Smith: Ergonomic Makefile Architect

## Purpose
Generate production-grade, self-documenting, and portable `Makefile` configurations tailored to the repository's exact tech stack(s) and the host machine's available build tools.

## Execution Workflow

### Phase 1: Host Tooling & Existing File Audit
Before reading application code, inspect the environment and root directory:
1. **Check Build Binaries:** Run `command -v make gmake cmake ninja` to verify installed build tools.
   - If `make` is missing, warn the user and provide the exact install command for their OS (e.g., `xcode-select --install` / `brew install make` on macOS, `apt install build-essential` on Debian/Ubuntu, `choco install make` or `scoop install make` on Windows, or recommend WSL).
2. **Check Existing Build Files:** Look for `Makefile`, `GNUmakefile`, `makefile`, or `CMakeLists.txt`.
   - If any exist, **stop and ask** the user whether to overwrite, wrap existing targets, or migrate them before modifying files.
   - If a `justfile` or `Taskfile.yml` exists, wrap or mention its tasks (e.g., `test: ; just test`) rather than duplicating their logic.
3. **CMake Decision Rule:** If the project is C/C++ with multiple external dependencies, sub-libraries, or cross-platform build requirements—and `cmake` is installed—generate both a `CMakeLists.txt` and a thin root `Makefile` that wraps `cmake -B build` and `cmake --build build`.
   - If the project qualifies but `cmake` is **not** installed, generate a plain `Makefile` instead and tell the user how to install cmake (`brew install cmake`, `apt install cmake`, `choco install cmake`) so they can migrate later.

### Phase 2: Additive Repository Fingerprinting
Scan the root directory and top-level subdirectories (`services/`, `apps/`, `packages/`, `backend/`, `frontend/`, `cmd/`) to detect **all** present languages, package managers, entry points, and task runners:

| Indicator Files | Detected Stack | Standard Targets to Generate |
| :--- | :--- | :--- |
| `go.mod` | Go | `build` (with `-ldflags`), `run`, `test`, `test-race` (needs cgo), `vet`, `tidy`, `clean` |
| `Cargo.toml` | Rust | `build`, `release`, `run`, `test`, `clippy`, `fmt`, `clean` |
| `pyproject.toml`, `requirements.txt` | Python | `venv`/`sync`, `run`, `test`, `lint`, `clean`. Honor existing lockfiles: `uv.lock` → uv, `poetry.lock` → poetry, `pdm.lock` → pdm; otherwise `uv` if installed, else `venv`+`pip` |
| `package.json` | Node / TS | Wrap detected runner (`pnpm`/`npm`/`yarn`/`bun`): `install`, `dev`, `build`, `test`, `lint` |
| `*.c`, `*.cc`, `*.cpp`, `*.h` sources | C / C++ | Compiler detection (`CC`/`CXX`), auto-header deps (`-MMD -MP`), `debug`, `release`, `clean`. A `src/` or `include/` directory alone does **not** indicate C/C++. |
| `Dockerfile`, `docker-compose.yml` | Containers | `docker-build`, `up`, `down`, `logs` |

**Multi-Stack / Monorepo Rule:**
- Do **not** stop at the first detected stack. Fingerprinting is **additive**.
- If multiple stacks exist (e.g., Go backend + Node frontend), namespace stack-specific targets (`build-api`, `build-web`, `test-api`, `test-web`) and create unified umbrella targets (`build`, `test`, `dev`, `clean`).
- Run sub-targets with `$(MAKE) -C <dir> <target>` when the subdirectory has its own Makefile; otherwise use `cd <dir> && <cmd>` on a **single** recipe line (each recipe line runs in a separate shell, so a `cd` on its own line has no effect on the next).
- Always inspect existing scripts (`package.json` scripts, `pyproject.toml` scripts, `cmd/` in Go) so generated targets call actual entry points rather than guessing.
- **Go version stamping:** Only add `-X main.version=...` to the linker flags if `grep -rn 'var version' <main package>` finds a `version` variable in package `main`; otherwise omit the `-X` flag.

### Phase 3: Makefile Design Standards
Every generated `Makefile` must follow these strict rules:

1. **Defensive Header & Opt-In `.env` Loading:**
   Use bash with `-eo pipefail` set directly in `SHELL` (Make 3.81 ignores `.SHELLFLAGS`; make appends `-c` itself). Capture the Makefile's own path before any `include` so `help` never scans included files:
   ```makefile
   SHELL := /usr/bin/env bash -eo pipefail
   .DEFAULT_GOAL := help
   THIS_MAKEFILE := $(lastword $(MAKEFILE_LIST))
   ```
   Only add `.env` loading if the repo already has a `.env` or `.env.example`. Make parses `.env` as Makefile syntax, so: values must be **unquoted** (quotes stay literal), any `$` must be written `$$`, and never use a bare `export` (it exports every make variable to all child processes). Export only named variables:
   ```makefile
   -include .env
   export APP_ENV APP_PORT
   ```
   *(Note: If targeting Windows without Git Bash/WSL, fall back to `SHELL := /bin/sh` and drop bash-only options.)*

2. **Overridable Variables & Safe Git Metadata:**
   Command-line overrides (`make GO_LDFLAGS="..." build`) already beat both `:=` and `=`; `?=` additionally lets *environment* variables override. Use `?=` only where an environment override is desired, and give such variables namespaced names (`GO_*`, `APP_*`, etc.) rather than generic ones (`LDFLAGS`, `CFLAGS` unless the project is C, `PORT`, `GO`, `BIN_DIR`) that commonly exist in users' shells (e.g., Homebrew's `LDFLAGS=-L/opt/homebrew/...` would otherwise leak into `go build -ldflags`). Use `:=` for everything else. Resolve Git metadata with fallbacks:
   ```makefile
   GIT_COMMIT := $(shell git rev-parse --short HEAD 2>/dev/null || echo "dev")
   ```

3. **Opt-In Colored Output (`COLOR ?= 0` + `NO_COLOR` Compliance):**
   Keep output plain and CI/log-safe by default (`COLOR ?= 0`). Enable ANSI colors only when `COLOR=1` is passed AND `NO_COLOR` is not set. Generate escape codes with `printf` (never paste raw ESC bytes into the file):
   ```makefile
   COLOR ?= 0
   ifndef NO_COLOR
   ifeq ($(COLOR),1)
     CYAN  := $(shell printf '\033[36m')
     GREEN := $(shell printf '\033[32m')
     RESET := $(shell printf '\033[0m')
   endif
   endif
   ```

4. **Self-Documenting `help` Target:**
   Annotate every public target with `## Description` and include an aligned `awk` parser that reads only `$(THIS_MAKEFILE)` (always escape awk fields as `$$1` and `$$2` so `make` does not expand them). The awk prints `##` text verbatim, so don't put make variables in `##` comments—write plain text:
   ```makefile
   .PHONY: help
   help: ## Show available targets
   	@awk 'BEGIN {FS = ":.*##"; printf "\nUsage:\n  make $(CYAN)<target>$(RESET) [COLOR=1]\n\nTargets:\n"} \
   		/^[a-zA-Z0-9_.\/-]+:.*##/ { printf "  $(CYAN)%-16s$(RESET) %s\n", $$1, $$2 }' $(THIS_MAKEFILE)
   ```

5. **Explicit `.PHONY` & Quiet Recipes:**
   - Declare `.PHONY: <target>` directly above every non-file target.
   - Prefix noisy shell commands with `@` and print concise status lines (`@printf "$(CYAN)→ Building...$(RESET)\n"`).

## Reference Output Example
When run on a Go repository (that has a `.env.example` and a `var version` in package `main`), the generated `Makefile` should look like this:

```makefile
# ==============================================================================
# Project Makefile
# ==============================================================================

SHELL := /usr/bin/env bash -eo pipefail
.DEFAULT_GOAL := help
THIS_MAKEFILE := $(lastword $(MAKEFILE_LIST))

# Optional local overrides: unquoted values, write $ as $$
-include .env
export APP_ENV APP_PORT

# --- Variables ----------------------------------------------------------------
APP_NAME   ?= service
GO         := go
BIN_DIR    := bin
MAIN_PKG   := ./cmd/$(APP_NAME)
GIT_COMMIT := $(shell git rev-parse --short HEAD 2>/dev/null || echo "dev")
# -X main.version only because package main declares `var version string`
GO_LDFLAGS ?= -s -w -X main.version=$(GIT_COMMIT)

# --- Output Formatting --------------------------------------------------------
# Pass COLOR=1 to enable ANSI colors (respects NO_COLOR)
COLOR ?= 0
ifndef NO_COLOR
ifeq ($(COLOR),1)
  CYAN  := $(shell printf '\033[36m')
  GREEN := $(shell printf '\033[32m')
  RESET := $(shell printf '\033[0m')
endif
endif

# --- Build & Run --------------------------------------------------------------
.PHONY: build
build: ## Compile binary into the bin directory
	@printf "$(CYAN)→ Building $(APP_NAME) ($(GIT_COMMIT))...$(RESET)\n"
	@mkdir -p $(BIN_DIR)
	$(GO) build -ldflags="$(GO_LDFLAGS)" -o $(BIN_DIR)/$(APP_NAME) $(MAIN_PKG)

.PHONY: run
run: ## Run the application locally
	@printf "$(GREEN)→ Running $(APP_NAME)...$(RESET)\n"
	$(GO) run $(MAIN_PKG)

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
	@printf "$(CYAN)→ Cleaning $(BIN_DIR)/...$(RESET)\n"
	rm -rf $(BIN_DIR)

.PHONY: help
help: ## Show available targets
	@awk 'BEGIN {FS = ":.*##"; printf "\nUsage:\n  make $(CYAN)<target>$(RESET) [COLOR=1]\n\nTargets:\n"} \
		/^[a-zA-Z0-9_.\/-]+:.*##/ { printf "  $(CYAN)%-16s$(RESET) %s\n", $$1, $$2 }' $(THIS_MAKEFILE)
```

## Critical Guardrails
- **GNU Make 3.81 Compatibility (macOS Default):** Apple ships GNU Make 3.81 by default. Never use GNU Make 3.82+/4.0+ exclusive syntax such as `.ONESHELL:`, `.SHELLFLAGS` (silently ignored by 3.81), `!=` shell assignment, or `$(file ...)` unless `gmake` is explicitly required.
- **Hard Tabs Only:** Recipes **must** be indented with a literal tab character (`\t`), never spaces.
- **Double-Dollar Escaping (`$$`):** Always escape shell and `awk` variables inside recipes as `$$1`, `$$2`, `$$VAR` so `make` passes them intact to the subshell.
- **POSIX & macOS Portability:** Avoid `sed -i` (GNU and BSD syntax differ); write to a temp file and `mv`, or use another portable approach. Prefer POSIX utilities.
- **Verify Before Finishing:** After writing the `Makefile`, run `make help` (and `make -n <primary-target>` dry-run) to confirm zero syntax or separator errors.
- **Report to the User:** After verification, show the user the `make help` output, list the files written, and state any assumptions made (e.g., `MAIN_PKG`, detected package managers/runners, whether `-X main.version` or `.env` loading was included).
