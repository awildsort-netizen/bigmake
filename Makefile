SHELL := /bin/sh

PROJECT_ROOT := $(CURDIR)

BIGMAKE_PREFIX ?= $(HOME)/.local/bin
BIGMAKE_SHARE_DIR ?= $(HOME)/.local/share/bigmake
ZSHRC ?= $(HOME)/.zshrc
PLUGIN_SOURCE_LINE := source "$(BIGMAKE_SHARE_DIR)/bigmake.plugin.zsh"

SKILLS := field naming scoring make
SKILLS_ROOT ?= skills
FORGE_SKILLS_DIR ?= $(HOME)/.forge/skills

FEATURES_ROOT ?= features

.PHONY: install install-bigmake install-skills uninstall uninstall-bigmake uninstall-skills list check check-skills check-features registry

install: install-bigmake install-skills

install-bigmake:
	@mkdir -p "$(BIGMAKE_PREFIX)" "$(BIGMAKE_SHARE_DIR)" "$$(dirname "$(ZSHRC)")"
	@ln -sfn "$(PROJECT_ROOT)/bin/bigmake" "$(BIGMAKE_PREFIX)/bigmake"
	@ln -sfn "$(PROJECT_ROOT)/bigmake.plugin.zsh" "$(BIGMAKE_SHARE_DIR)/bigmake.plugin.zsh"
	@touch "$(ZSHRC)"
	@if grep -Fqx '$(PLUGIN_SOURCE_LINE)' "$(ZSHRC)"; then \
		printf 'Shell config already includes bigmake plugin:\n  %s\n\n' "$(ZSHRC)"; \
	else \
		printf '\n# bigmake plugin\n%s\n' '$(PLUGIN_SOURCE_LINE)' >> "$(ZSHRC)"; \
		printf 'Added bigmake plugin to shell config:\n  %s\n\n' "$(ZSHRC)"; \
	fi
	@printf 'Installed bigmake to:\n  %s/bigmake\n\n' "$(BIGMAKE_PREFIX)"
	@printf 'Reload your shell:\n  exec zsh\n\n'
	@printf 'Optional make wrapper:\n  alias make='\''%s/bigmake'\''\n' "$(BIGMAKE_PREFIX)"

install-skills: check-skills
	@mkdir -p "$(FORGE_SKILLS_DIR)"
	@for skill in $(SKILLS); do \
		mkdir -p "$(FORGE_SKILLS_DIR)/$$skill"; \
		cp -R "$(SKILLS_ROOT)/$$skill/." "$(FORGE_SKILLS_DIR)/$$skill/"; \
		printf 'Installed %s -> %s\n' "$$skill" "$(FORGE_SKILLS_DIR)/$$skill"; \
	done

uninstall: uninstall-bigmake uninstall-skills

uninstall-bigmake:
	@rm -f "$(BIGMAKE_PREFIX)/bigmake" "$(BIGMAKE_SHARE_DIR)/bigmake.plugin.zsh"
	@printf 'Removed %s/bigmake\n' "$(BIGMAKE_PREFIX)"
	@printf 'Removed %s/bigmake.plugin.zsh\n' "$(BIGMAKE_SHARE_DIR)"

uninstall-skills:
	@for skill in $(SKILLS); do \
		rm -rf "$(FORGE_SKILLS_DIR)/$$skill"; \
		printf 'Removed %s\n' "$(FORGE_SKILLS_DIR)/$$skill"; \
	done

list:
	@printf 'bigmake -> %s/bigmake\n' "$(BIGMAKE_PREFIX)"
	@printf 'bigmake.plugin.zsh -> %s/bigmake.plugin.zsh\n' "$(BIGMAKE_SHARE_DIR)"
	@printf 'feature registry -> %s/registry.json\n' "$(PROJECT_ROOT)/build"
	@for skill in $(SKILLS); do \
		printf '%s -> %s\n' "$(SKILLS_ROOT)/$$skill" "$(FORGE_SKILLS_DIR)/$$skill"; \
	done

check: check-skills check-features
	@test -f "bin/bigmake" || { printf 'Missing required file: bin/bigmake\n' >&2; exit 1; }
	@test -f "bin/compile-registry" || { printf 'Missing required file: bin/compile-registry\n' >&2; exit 1; }
	@test -f "bigmake.plugin.zsh" || { printf 'Missing required file: bigmake.plugin.zsh\n' >&2; exit 1; }

check-features: registry

registry:
	@"$(PROJECT_ROOT)/bin/compile-registry"

check-skills:
	@for skill in $(SKILLS); do \
		test -f "$(SKILLS_ROOT)/$$skill/SKILL.md" || { \
			printf 'Missing required file: %s/SKILL.md\n' "$(SKILLS_ROOT)/$$skill" >&2; \
			exit 1; \
		}; \
	done
