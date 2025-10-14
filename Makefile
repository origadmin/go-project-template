# Makefile for the goexts/generic project

.PHONY: help all test lint

# Define the default target. This will run when you just type `make`.
all: test lint

help: ## ✨ Show this help message
	@echo "Usage: make <target>"
	@echo ""
	@echo "Targets:"
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-15s\033[0m %s\n", $$1, $$2}'

test: ## 🧪 Run all Go tests
	@echo "Running tests..."
	@go test -v -race -cover ./...

lint: ## 🧹 Lint the codebase with golangci-lint
	@echo "Running linter..."
	@golangci-lint run ./...

# Note: To use the 'lint' target, you need to install golangci-lint first.
# See: https://golangci-lint.run/usage/install/

# To ensure that targets like 'test' and 'lint' always run, even if files
# with those names exist, we declare them as .PHONY.
.PHONY: all help test lint

# --- Common Build/Release Variables and Targets (from template) ---

ifeq ($(GOHOSTOS), windows)
	# gitHash Current commit id, same as gitCommit result
	gitHash = $(shell git rev-parse HEAD)
	VERSION=$(shell git describe --tags --always)
	BRANCH = $(shell git rev-parse --abbrev-ref HEAD)
	HEAD_TAG=$(shell git tag --points-at '${gitHash}')

	BUILT_DATE = $(shell powershell -Command "Get-Date -Format 'yyyy-MM-ddTHH:mm:ssK'")
	TREE_STATE = $(shell powershell -Command "if ((git status) -match 'clean') { 'clean' } else { 'dirty' }")
	TAG = $(shell powershell -Command "if ((git tag --points-at '${gitHash}') -match '^v') { '$(HEAD_TAG)' } else { '${gitHash}' }")
	COMMIT = $(shell git log --pretty=format:'%h' -n 1)
else
	# gitHash Current commit id, same as gitCommit result
    gitHash = $(shell git rev-parse HEAD)
	VERSION=$(shell git describe --tags --always)
	BRANCH = $(shell git rev-parse --abbrev-ref HEAD)
	HEAD_TAG=$(shell git tag --points-at '${gitHash}')

    BUILT_DATE = $(shell TZ=Asia/Shanghai date +%FT%T%z)
    TREE_STATE := $(if $(shell git status | grep -q 'clean'),clean,dirty)
    TAG = $(shell if git tag --points-at "${gitHash}" | grep -q '^v'; then echo $(HEAD_TAG); else echo ${gitHash}; fi)
	COMMIT = $(shell git log --pretty=format:'%h' -n 1)
endif

# Placeholder for project name, to be replaced when generating a new project
MODULE_PATH=github.com/origadmin/{{.ProjectName}}/version
LDFLAGS := -X $(MODULE_PATH).gitTag=$(TAG) \
           -X $(MODULE_PATH).buildDate=$(BUILT_DATE) \
           -X $(MODULE_PATH).gitCommit=$(COMMIT) \
           -X $(MODULE_PATH).gitTreeState=$(TREE_STATE) \
           -X $(MODULE_PATH).gitBranch=$(BRANCH) \
           -X $(MODULE_PATH).version=$(VERSION)

.PHONY: version
# run version example
version:
	go run -ldflags "$(LDFLAGS)" $(BUILD_FLAGS) -gcflags=all="-N -l" ./cmd/version/main.go

.PHONY: build-gins
# build protoc-gen-go-gins with current snapshot to dist
build-gins:
	goreleaser build --single-target --clean --snapshot -f ./cmd/protoc-gen-go-gins/.goreleaser.yaml

.PHONY: release-gins
# release
release-gins:
	goreleaser release --clean -f ./cmd/protoc-gen-go-gins/.goreleaser.yaml
