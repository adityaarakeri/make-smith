<div align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="./assets/hero-dark.svg" />
    <source media="(prefers-color-scheme: light)" srcset="./assets/hero-light.svg" />
    <img alt="make-smith" src="./assets/hero-light.svg" width="760" />
  </picture>

  <p><strong>An agent skill that fingerprints your repo and generates GNU Make 3.81-safe Makefiles.</strong></p>

  <p>
    <a href="#install">Install</a> &middot;
    <a href="#what-it-prevents">What It Prevents</a> &middot;
    <a href="#supported-stacks">Supported Stacks</a> &middot;
    <a href="#workflow">Workflow</a> &middot;
    <a href="#reference-output">Reference Output</a>
  </p>

  <p>
    <img alt="GNU Make 3.81+" src="https://img.shields.io/badge/GNU_Make-3.81%2B-10b981?style=flat-square" />
    <a href="./SKILL.md"><img alt="Agent Skill: SKILL.md" src="https://img.shields.io/badge/Agent_Skill-SKILL.md-0ea5e9?style=flat-square" /></a>
    <img alt="License: MIT" src="https://img.shields.io/badge/License-MIT-6b7280?style=flat-square" />
  </p>
</div>

<div align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="./assets/demo-dark.svg" />
    <source media="(prefers-color-scheme: light)" srcset="./assets/demo-light.svg" />
    <img alt="Terminal output from make COLOR=1 help and make APP_NAME=worker build" src="./assets/demo-light.svg" width="760" />
  </picture>
</div>

## Install

```bash
npx skills add adityaarakeri/make-smith
```

Once installed, ask your coding agent in any repository:

- *"Create a Makefile for this repo"*
- *"Use make-smith to generate build targets for this project"*
- *"Modernize our existing Makefile with a help menu and clean targets"*

<details>
<summary><strong>Manual installation (Claude Code, OpenCode, Codex CLI)</strong></summary>

Copy `SKILL.md` into your agent's global or project-level skills directory:

```bash
# Claude Code (OpenCode also reads this directory)
mkdir -p ~/.claude/skills/make-smith
cp SKILL.md ~/.claude/skills/make-smith/SKILL.md

# Shared agents directory (Codex CLI and compatible agents)
mkdir -p ~/.agents/skills/make-smith
cp SKILL.md ~/.agents/skills/make-smith/SKILL.md
```

</details>

<details>
<summary><strong>Table of Contents</strong></summary>

- [Install](#install)
- [What It Prevents](#what-it-prevents)
- [Supported Stacks](#supported-stacks)
- [Workflow](#workflow)
- [Reference Output](#reference-output)
- [License](#license)

</details>

## What It Prevents

Ad-hoc Makefiles written by coding agents routinely break on Apple's stock GNU Make 3.81, leak Homebrew shell flags into Go or Rust builds, or overwrite existing task runners without asking. `make-smith` encodes strict host checks, variable scoping, and portability guardrails directly in [`SKILL.md`](./SKILL.md).

| Failure Mode | Ad-Hoc Makefile | `make-smith` |
| :--- | :--- | :--- |
| macOS Make 3.81 | Uses `.ONESHELL`, `.SHELLFLAGS`, `!=`, or `$(file ...)` | Uses `SHELL := /usr/bin/env bash -eo pipefail` only |
| Env var leaks | Overloads `LDFLAGS`, `PORT`, `GO` with `?=` | Namespaces overrides (`GO_LDFLAGS`, `APP_NAME`), `:=` default |
| Existing build files | Silently clobbers `Makefile` or ignores `justfile` | Stops to ask on `Makefile`/`CMakeLists.txt`; wraps `just`/`Taskfile` |
| CI / log noise | Hardcodes ANSI escapes or raw ESC bytes | `COLOR ?= 0` default, `COLOR=1` opt-in, respects `NO_COLOR` |
| Multi-stack repos | Stops at first language or guesses entrypoints | Additive targets (`build-api`, `build-web`) + umbrella `build` |
| Broken recipes | Space indentation, unescaped `$1`, GNU `sed -i` | Hard tabs, `$$` escaping, POSIX utils, `make -n` verified |

**Honest tradeoffs:** If your team standardizes on `just`, `Taskfile.yml`, or Bazel, keep those native runners instead of adding Make on top. When `.env` or `.env.example` is present, `-include .env` parses it with Make syntax (unquoted values, `$$` for literal `$`, and explicit named `export`).

## Supported Stacks

`make-smith` scans the root directory plus `services/`, `apps/`, `packages/`, `backend/`, `frontend/`, and `cmd/`, inspecting real scripts (`package.json`, `pyproject.toml`, Go `cmd/`) instead of guessing entrypoints.

| Indicators | Stack | Generated Targets |
| :--- | :--- | :--- |
| `go.mod` | Go | `build`, `run`, `test`, `test-race`, `vet`, `tidy`, `clean` |
| `Cargo.toml` | Rust | `build`, `release`, `run`, `test`, `clippy`, `fmt`, `clean` |
| `pyproject.toml`, `requirements.txt` | Python | `venv`/`sync`, `run`, `test`, `lint`, `clean` (`uv`, `poetry`, `pdm`, `pip`) |
| `package.json` | Node / TS | `install`, `dev`, `build`, `test`, `lint` (`pnpm`, `npm`, `yarn`, `bun`) |
| `*.c`, `*.cc`, `*.cpp`, `*.h` | C / C++ | `debug`, `release`, `clean`, `-MMD -MP` (`CMakeLists.txt` when multi-dep) |
| `Dockerfile`, `docker-compose.yml` | Containers | `docker-build`, `up`, `down`, `logs` |

Go linker version stamping (`-X main.version=...`) is only emitted when `var version` exists in package `main`. Multi-dependency C/C++ projects with `cmake` installed get a `CMakeLists.txt` paired with a thin root `Makefile` wrapper.

## Workflow

```mermaid
flowchart LR
  A["1. Audit Host & Files"] --> B["2. Fingerprint Stacks"] --> C["3. Emit Make 3.81 File"] --> D["4. Verify (make help & -n)"]
```

Before writing anything, the skill runs `command -v make gmake cmake ninja` and provides OS-specific install commands (`xcode-select --install`, `brew`, `apt`, `choco`/`scoop`, or WSL) if `make` is absent. After generating the `Makefile`, it verifies syntax and target layout with `make help` and `make -n`.

### Using the Generated Makefile

```bash
# View all available targets (plain text by default)
make

# Enable ANSI colors on demand (respects NO_COLOR)
make COLOR=1 help

# Override default variables on the fly
make APP_NAME=worker GO_LDFLAGS="-s -w" build
```

## Reference Output

<details>
<summary><strong>Example generated Makefile (Go repo with .env.example)</strong></summary>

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

</details>

<details>
<summary><strong>Repository structure</strong></summary>

```text
make-smith/
├── LICENSE
├── README.md
├── SKILL.md
└── assets/
    ├── build_hero.py
    ├── demo-dark.svg
    ├── demo-light.svg
    ├── hero-dark.svg
    ├── hero-light.svg
    ├── social-preview.png
    └── social-preview.svg
```

</details>

## License

[MIT](./LICENSE)
