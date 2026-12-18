# GNU Make 3.81 and shell conventions

Use the oldest supported Make for verification. Check the version even when the executable is named gmake. Avoid .ONESHELL, .SHELLFLAGS, != assignment and $(file ...) on 3.81. Use POSIX sh for simple recipes. When Bash and pipeline failure handling are required and available, use the example header. Native Windows needs a verified shell or native commands.

- Keep each recipe line self-contained. Join dependent commands with &&. Avoid sed -i differences between BSD and GNU tools.
- Quote shell paths and use printf with a fixed format. Escape shell and awk dollars as $$ in recipes. Quoting a Make expansion does not make arbitrary untrusted text safe.
- Use := for computed defaults and ?= for intended environment overrides. Both normally allow command-line overrides. Namespace stack-specific options such as GO_LDFLAGS. Keep conventional C flags for C builds.
- For new files set .DEFAULT_GOAL := help and capture THIS_MAKEFILE := $(lastword $(MAKEFILE_LIST)) before includes. Mark public actions with ## followed by plain text. Scan only intended files. List public included fragments explicitly if needed. Preserve an existing help system when extending a project.
- Default to plain output. If adding color, generate escapes with printf only for COLOR=1 when NO_COLOR is absent. Check plain, colored and NO_COLOR output.
