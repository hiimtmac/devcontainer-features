DEFAULT_BASE_IMAGE ?= mcr.microsoft.com/devcontainers/base:ubuntu
SWIFTLY_BASE_IMAGE  ?= mcr.microsoft.com/devcontainers/base:ubuntu-24.04

.DEFAULT_GOAL := test
.PHONY: test test-claude-code test-grok-build test-swiftly

## Run every feature's test suite. Requires the devcontainer CLI on PATH:
## https://github.com/devcontainers/cli
test: test-claude-code test-grok-build test-swiftly

test-claude-code:
	devcontainer features test --features claude-code --base-image $(DEFAULT_BASE_IMAGE) .

test-grok-build:
	devcontainer features test --features grok-build --base-image $(DEFAULT_BASE_IMAGE) .

## swiftly must be pinned to a specific Ubuntu version: swiftly's OS
## detection rejects unsupported/untested releases (e.g. the current
## floating :ubuntu tag resolved to one it didn't recognize during
## development). See src/swiftly/README.md#requirements.
test-swiftly:
	devcontainer features test --features swiftly --base-image $(SWIFTLY_BASE_IMAGE) .