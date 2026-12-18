# Workspaces and parallel builds

Read workspace membership and exclusions first (go.work, Cargo workspace, package.json, pnpm-workspace.yaml or Python workspace metadata). Follow declared paths beyond conventional directories. Skip generated output, vendored dependencies and unrelated examples.

Prefer one native workspace command when it covers the requested packages. Otherwise namespace component goals and aggregate only supported operations. For example, given an API with its own Makefile and a web package with a pnpm build script:

```makefile
.PHONY: build build-api build-web
build: build-api build-web ## Build both applications

build-api: ## Build the API
	$(MAKE) -C services/api build

build-web: ## Build the web app
	cd apps/web && pnpm run build
```

Use $(MAKE) to propagate flags and jobserver settings. Keep recursive calls on separate recipe lines because Make may execute the entire line during a dry run. Avoid forcing a nested job count.

Model dependencies explicitly. If both builds need a generated client, give them the same file prerequisite with the schema as its input. Avoid duplicate writers, shared scratch paths and clean/build races. Exercise independent goals with -j2 in a safe workspace. For long-running dev servers, use an existing supervisor or separate goals so one server cannot block startup of the next.
