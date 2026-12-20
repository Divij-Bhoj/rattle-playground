# rattle-playground. Run `make help` for the list.

SHELL := /bin/bash
.DEFAULT_GOAL := help

.PHONY: help setup fetch check build build-bg progress verify demo lint

help: ## List the commands
	@grep -E '^[a-z-]+:.*## ' $(MAKEFILE_LIST) | awk -F ':.*## ' '{ printf "  make %-10s %s\n", $$1, $$2 }'

setup: ## Install the tools and clone Rattle (the dev container does this for you)
	@bash scripts/setup.sh

fetch: ## Download the prebuilt compiler (setup does this for you)
	@bash scripts/fetch.sh

check: ## Check that this machine can build Rattle
	@bash scripts/check-host.sh

build: ## Build the compiler from source (hours); re-run it to resume
	@bash scripts/build.sh

build-bg: ## Build in the background, so closing the browser tab doesn't stop it
	@bash scripts/build.sh --background

progress: ## Follow the log of a background build
	@bash scripts/build.sh --progress

verify: ## Prove the three starter programs and run the demo
	@bash scripts/verify.sh

demo: ## Run the demo without re-proving anything that hasn't changed
	@bash scripts/verify.sh --demo

lint: ## Lint the scripts and config (what CI runs)
	@bash scripts/lint.sh
