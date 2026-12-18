# make-smith

An agent skill that inspects your local build toolchain (`make`, `gmake`, `cmake`, `ninja`) and fingerprints your repository to generate a clean, self-documenting, GNU Make 3.81-compatible `Makefile` (and `CMakeLists.txt` when needed).

## Features

- **Toolchain Detection:** Checks whether `make`, `gmake`, `cmake`, or `ninja` are installed on the host and provides OS-specific install commands if missing (on Windows it suggests `choco install make`, `scoop install make`, or WSL).
- **macOS GNU Make 3.81 Compatible:** Avoids Make 3.82+/4.0+ features (`.ONESHELL`, `!=`, `.SHELLFLAGS`, `$(file ...)`) so generated Makefiles run cleanly out of the box on macOS and Linux. Strict mode is enabled via `SHELL := /usr/bin/env bash -eo pipefail`, which works on 3.81.
- **Env-Safe Variables:** Overridable variables are namespaced (e.g. `GO_LDFLAGS` rather than `LDFLAGS`) so shell environment variables like Homebrew's `LDFLAGS` don't leak into builds.
- **Safe Conflict Handling:** Detects existing `Makefile` or `CMakeLists.txt` files and asks before overwriting or wrapping them.
- **Additive Multi-Stack Fingerprinting:** Inspects `go.mod`, `Cargo.toml`, `pyproject.toml`, `package.json`, C/C++ sources, and Docker files—namespacing targets (`build-api`, `build-web`) with unified umbrella targets (`build`, `test`) for monorepos.
- **Optional `.env` Loading:** Only added when the repo has a `.env` or `.env.example`. Loads it via `-include .env` without failing in CI environments where `.env` is absent. Note that make parses `.env` as Makefile syntax (no quotes; write `$` as `$$`), and only the named variables are exported.
- **CMake Integration:** Generates a `CMakeLists.txt` paired with a thin root `Makefile` wrapper for multi-dependency C/C++ projects.
- **Self-Documenting CLI:** Running `make` or `make help` prints an aligned, auto-generated menu of available targets from `##` inline comments.
- **Opt-In Terminal Colors (`NO_COLOR` Compliant):** Plain, CI/log-safe output by default (`COLOR=0`). Pass `COLOR=1` to enable ANSI colors on demand, while respecting `NO_COLOR`.

## Installation

### Using `npx skills`
```bash
npx skills add adityaarakeri/make-smith
```

### Manual Installation
Copy the `make-smith` directory into your agent's global or project-level skills folder (check your agent's docs for its skills path):

```bash
# Claude Code (OpenCode also reads this directory)
mkdir -p ~/.claude/skills/make-smith
cp SKILL.md ~/.claude/skills/make-smith/SKILL.md

# Or the shared agents directory used by other agents, such as Codex CLI
mkdir -p ~/.agents/skills/make-smith
cp SKILL.md ~/.agents/skills/make-smith/SKILL.md
```

## Usage

Once installed, ask your coding agent to initialize or modernize a `Makefile` in any repository:

- *"Create a Makefile for this repo"*
- *"Use make-smith to generate build targets for this project"*
- *"Modernize our existing Makefile with a help menu and clean targets"*

### Using the Generated Makefile

```bash
# View all available targets (plain text by default)
make

# View targets with ANSI colors enabled
make COLOR=1 help

# Override default variables on the fly
make APP_NAME=worker GO_LDFLAGS="-s -w" build
```

## Directory Structure

```text
make-smith/
├── README.md
└── SKILL.md
```

## License

MIT
