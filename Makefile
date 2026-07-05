.DEFAULT_GOAL:= help

#. Contents
#. (Search for the number inside the [] to locate the item.)
#.
#. [006] Top level environment
#. [17] Flake Hosts
#.
#. (`grep -e '^\#\. '` to extract internal documentation.)

#. ###########################
#. [006] Top level environment
#. ###########################
ROOT:= $(shell git rev-parse --show-toplevel)
NIXROOT = $(ROOT)/nixos
STOW:= $(ROOT)/stow
#. [006] Top level environment

#. ################
#. [17] Flake Hosts
#. ################
FLAKE_ASGARD:= path:$(NIXROOT)\#Asgard
#. [17] Flake Hosts

.PHONY: help
help: ## Show this help page
	@printf '\n'
	@printf '%s\n' 'DOTFILES(1)'
	@printf '\n'
	@printf '%s\n' 'NAME'
	@printf '    %s\n' 'Makefile - task runner for dotfiles and host-specific NixOS actions'
	@printf '\n'
	@printf '%s\n' 'SYNOPSIS'
	@printf '    %s\n' 'make <target>'
	@printf '\n'
	@printf '%s\n' 'DESCRIPTION'
	@printf '    %s\n' 'Top-level task runner for dotfiles, NixOS hosts, and future per-host'
	@printf '    %s\n' 'or per-subproject automation.'
	@printf '\n'
	@printf '%s\n' 'NOTES'
	@printf '    %s\n' 'The claude stow package depends on the scripts package: /commit and'
	@printf '    %s\n' '/push shell out to executables (repo-info, do-commit, flake8-diff,'
	@printf '    %s\n' '...) that live under stow/scripts, not stow/claude. Run both'
	@printf '    %s\n' '"make link-claude" and "make link-scripts" (or just "make link") on'
	@printf '    %s\n' 'a fresh machine, not link-claude alone.'
	@printf '\n'
	@printf '%s\n' 'TARGETS'
	@awk '\
		BEGIN { FS=":.*## " } \
		/^[a-zA-Z0-9_.\%-]+:.*## / { \
			printf "    %-24s %s\n", $$1, $$2 \
		}' $(MAKEFILE_LIST)
	@printf '\n'

asgard-nix-%: ## Run nixos/Makefile target % for host Asgard
	$(MAKE) -C $(NIXROOT) $* FLAKE='$(FLAKE_ASGARD)'
	
.PHONY: nix-%
nix-%: ## Show generic NixOS subproject help
	$(MAKE) -C $(NIXROOT) $*

.PHONY: link-%
link-%: ## Install given configuration to HOME.
	stow -d $(STOW) -t$(HOME) $*

.PHONY: link
link: ## Install all configurations to HOME.
	for p in $(STOW)/*; do \
		$(MAKE) "link-$$(basename -- $${p})"; \
		done

.PHONY: dotfiles-status
dotfiles-status: ## Show git status for the dotfiles repository
	git status --short

.PHONY: dotfiles-pull
dotfiles-pull: ## Pull the latest changes for the dotfiles repository
	git pull --ff-only
