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

For Google Antigravity (`agy`), install it directly as a plugin:

```bash
agy plugin install https://github.com/adityaarakeri/make-smith
```

Once installed, ask your coding agent in any repository:

- *"Create a Makefile for this repo"*
- *"Use make-smith to generate build targets for this project"*
- *"Modernize our existing Makefile with a help menu and clean targets"*

<details>
<summary><strong>Manual installation (Antigravity, Claude Code, OpenCode, Codex CLI)</strong></summary>

Copy the skill, references and validator into your agent's global or project-level skills directory:

```bash
# Google Antigravity (agy) global skills directory
mkdir -p ~/.gemini/config/skills/make-smith
cp -R SKILL.md references scripts ~/.gemini/config/skills/make-smith/

# Claude Code (OpenCode also reads this directory)
mkdir -p ~/.claude/skills/make-smith
cp -R SKILL.md references scripts ~/.claude/skills/make-smith/

# Shared agents directory (Codex CLI, Antigravity and compatible agents)
mkdir -p ~/.agents/skills/make-smith
cp -R SKILL.md references scripts ~/.agents/skills/make-smith/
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
| macOS Make 3.81 | Uses `.ONESHELL`, `.SHELLFLAGS`, `!=`, or `$(file ...)` | Uses portable recipes and checks the installed Make version |
| Env var leaks | Overloads `LDFLAGS`, `PORT`, `GO` with `?=` | Namespaces overrides (`GO_LDFLAGS`, `APP_NAME`), `:=` default |
| Existing build files | Silently clobbers `Makefile` or ignores `justfile` | Preserves existing goals and wraps native tasks |
| CI / log noise | Hardcodes ANSI escapes or raw ESC bytes | `COLOR ?= 0` default, `COLOR=1` opt-in, respects `NO_COLOR` |
| Multi-stack repos | Stops at first language or guesses entrypoints | Additive targets (`build-api`, `build-web`) + umbrella `build` |
| Broken recipes | Space indentation, unescaped `$1`, GNU `sed -i` | Hard tabs, `$$` escaping, POSIX utils, `make -n` verified |

The skill leaves dotenv parsing to the project loader. Including a dotenv file directly lets Make evaluate its contents as code.

## Supported Stacks

`make-smith` scans the root directory plus `services/`, `apps/`, `packages/`, `backend/`, `frontend/`, and `cmd/`, inspecting real scripts (`package.json`, `pyproject.toml`, Go `cmd/`) instead of guessing entrypoints.

| Indicators | Stack | Candidate Targets |
| :--- | :--- | :--- |
| `go.mod` | Go | `build`, `run`, `test`, `test-race`, `vet`, `tidy`, `clean` |
| `Cargo.toml` | Rust | `build`, `release`, `run`, `test`, `clippy`, `fmt`, `clean` |
| `pyproject.toml`, `requirements.txt` | Python | `venv`/`sync`, `run`, `test`, `lint`, `clean` (`uv`, `poetry`, `pdm`, `pip`) |
| `package.json` | Node / TS | `install`, `dev`, `build`, `test`, `lint` (`pnpm`, `npm`, `yarn`, `bun`) |
| `*.c`, `*.cc`, `*.cpp`, `*.h` | C / C++ | `debug`, `release`, `clean`, `-MMD -MP` (`CMakeLists.txt` when multi-dep) |
| `Dockerfile`, `docker-compose.yml` | Containers | `docker-build`, `up`, `down`, `logs` |

Go linker version stamping (`-X main.version=...`) is only emitted when `var version` exists in package `main`. New multi-library C/C++ projects may use a `CMakeLists.txt` paired with a thin root `Makefile` wrapper.

## Workflow

```mermaid
flowchart LR
  A["1. Audit Host & Files"] --> B["2. Fingerprint Stacks"] --> C["3. Emit Make 3.81 File"] --> D["4. Verify (make help & -n)"]
```

Ask for an audit to receive findings without edits, or request a migration to preserve existing public targets while updating their implementation. For new files, the skill checks available tools, workspace membership and CI commands before selecting targets.

### Using the Generated Makefile

```bash
# View all available targets (plain text by default)
make

# Enable ANSI colors on demand (respects NO_COLOR)
make COLOR=1 help

# Override default variables on the fly
make GO_LDFLAGS="-s -w" build
```

## Reference Output

See the [complete Go Makefile](references/examples.md) for a working help menu, version stamping and cleanup restricted to one binary.

## Verification

Run `sh tests/run.sh` from this repository. The suite extracts the Go example and checks cleanup, dotenv isolation and dry runs. Small Rust, Python, Node, C++ and mixed fixtures exercise the validator. They do not compile applications or test automatic stack detection. When `agy` is installed, the suite also validates `plugin.json` and tests installing the plugin into a temporary `HOME`.

In a trusted project with a safe help target, run `sh /path/to/make-smith/scripts/validate-makefile.sh build test` with the goals you want to check. Set `MAKE_BIN` to select a GNU Make executable. The script executes help and dry-runs the named goals. Review the Makefile first because parsing and recursive recipes can execute code even under `-n`.

## License

[MIT](./LICENSE)
