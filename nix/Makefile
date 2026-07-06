.DEFAULT_GOAL:= help

FLAKE?= path:.#Asgard
SYSTEM?= .#nixosConfigurations.Asgard.config.system.build.toplevel

.PHONY: help
help: ## Show this help page
	@printf '\n'
	@printf '%s\n' 'NIXOS(1)'
	@printf '\n'
	@printf '%s\n' 'NAME'
	@printf '    %s\n' 'Makefile - task runner for the Asgard NixOS configuration'
	@printf '\n'
	@printf '%s\n' 'SYNOPSIS'
	@printf '    %s\n' 'make <target>'
	@printf '\n'
	@printf '%s\n' 'DESCRIPTION'
	@printf '    %s\n' 'Convenience targets for building, checking, updating, and activating'
	@printf '    %s\n' 'the flake-based NixOS configuration for Asgard.'
	@printf '\n'
	@printf '%s\n' 'TARGETS'
	@awk '\
		BEGIN { FS=":.*## " } \
		/^[a-zA-Z0-9_.-]+:.*## / { \
			printf "    %-18s %s\n", $$1, $$2 \
		}' $(MAKEFILE_LIST)
	@printf '\n'

.PHONY: rebuild-switch
rebuild-switch: ## Build and switch to the current configuration
	sudo nixos-rebuild switch --flake $(FLAKE)

.PHONY: rebuild-boot
rebuild-boot: ## Build and set the configuration for next boot
	sudo nixos-rebuild boot --flake $(FLAKE)

.PHONY: rebuild-test
rebuild-test: ## Build and activate without changing boot entries
	sudo nixos-rebuild test --flake $(FLAKE)

.PHONY: build
build: ## Build the system derivation without activating it
	nix build $(SYSTEM)

.PHONY: dry-build
dry-build: ## Evaluate and build without realising outputs
	sudo nixos-rebuild dry-build --flake $(FLAKE)

.PHONY: check
check: ## Run flake checks
	nix flake check path:.

.PHONY: update
update: ## Update flake lock inputs
	nix flake update --flake path:.

.PHONY: gc
gc: ## Delete old generations and collect garbage
	sudo nix-collect-garbage -d

.PHONY: optimise
optimise: ## Optimise the Nix store for deduplication
	sudo nix store optimise

.PHONY: fmt
fmt: ## Format all Nix files below the current directory
	find . -name '*.nix' -print0 | xargs -0 nixfmt
