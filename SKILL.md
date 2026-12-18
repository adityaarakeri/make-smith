---
name: make-smith
description: Create, extend, migrate or audit GNU Makefiles for single projects and monorepos. Use for Make targets, self-documenting help menus, portable builds, task runner wrappers and Make integration with CMake.
---

# Make-Smith

## Match the request

- **Audit** — Report findings with file and line, impact, evidence and a suggested fix. Leave files untouched unless asked to apply changes.
- **Extend or migrate** — Patch the active file in place. Preserve public goals, variable overrides, default goal, include order and CI behavior. Keep aliases for renamed targets where practical. Ask only if an incompatible change or ambiguous ownership requires a decision.
- **Create** — Default to a self-documenting help goal and GNU Make 3.81 compatibility. Follow explicit project requirements for other versions.

## Inspect before generating

1. Check which of make and gmake are available and inspect their versions. Check relevant compilers, cmake, ninja and package managers separately. If a tool is missing, explain the host-specific installation or alternative and which checks remain unavailable.
2. Resolve the actual entry point from CI flags, working directories and GNU Make search order (GNUmakefile, makefile, Makefile). Inspect includes and generated-file notices. Edit the source of generated rules. Avoid shadowing existing files.
3. Map requested tasks to real scripts, build definitions, CI commands and documented entry points. Reuse existing just, Task, CMake or package runner tasks. Avoid copying CI-only setup, secrets or deployment steps.
4. Consult [language guidance](references/languages.md) for the detected stacks and [workspace guidance](references/monorepos.md) for multiple components. Scope changes to the requested tasks.

## Write recipes

- Follow [portability and help conventions](references/portability.md) for new files or compatibility work. See the [Go example](references/examples.md) for a complete help parser, color handling and fixed output cleanup.
- Use literal tabs, double shell and awk dollar signs, and declare action targets phony. Track real outputs with prerequisites. Keep a directory change and its command in the same shell.
- Leave dotenv parsing to the project's loader. Never automatically include or source .env. Make evaluates included files as code. Export only required names.
- Prefer native cleanup or remove specific generated files under a known project directory. Avoid recursive deletion based on overridable variables. Quote paths, reject symlinked output directories and keep user data intact.
- Offer doctor for concrete prerequisites and check for supported non-mutating checks. Separate formatting from format checks. Keep installs, publishing and destructive actions out of default goals.

## Verify and report

Inspect includes, parse-time expressions, help dependencies and recursive recipes first. Even dry runs can execute shell expressions, rebuild includes and run recursive or plus-prefixed recipes. Use static review for untrusted code.

For a trusted project with a safe help goal, run `sh <skill-dir>/scripts/validate-makefile.sh build test` from its root, substituting actual changed goals. It runs help and dry-runs each named goal. Set MAKE_BIN to select a GNU Make executable. For custom entry points or files without help, use the project's own invocation with -n for each relevant goal.

Compare output with actual commands, working directories and existing behavior. Check the default goal and help coverage. Run relevant safe builds or tests when feasible. Dry runs alone do not establish build success or compatibility with untested versions. Report changed files, useful invocations, assumptions, checks and remaining gaps.
