# Written by `make adopt` of llm_vibecoding_standard. Bare `make` prints help.
.DEFAULT_GOAL := help
# Prose width: this repository keeps 92 columns (standard default 128).
STANDARD_WIDTH = 92
include standard.mk

.PHONY: help
help: ## list targets (default; builds nothing)
	@grep -hE '^[a-zA-Z_-]+:.*## ' $(MAKEFILE_LIST) | \
		awk -F ':.*## ' '{ printf "  %-8s %s\n", $$1, $$2 }'

EMACS ?= emacs

.PHONY: packages epdfinfo test test-gui clangd clangd-install library-index macos-ports leftovers-check doctor
packages: ## byte-compile lib/ submodules; write lib/load-path.el, lib/autoloads.el
	$(EMACS) -Q --batch -l scripts/build-packages.el -f build-packages-batch

# Every check of the machine at once, each failure with its fix; reads, changes nothing
# (D-260, DESIGN 5.1).  Runs before `make packages' too.
doctor: ## list what the configuration needs and misses on this machine, with the fixes
	$(EMACS) -Q --batch -l scripts/doctor.el -f emacs-cpp-doctor-batch

# Apart from `packages', which needs no C compiler and no poppler (D-199).
epdfinfo: ## build pdf-tools' server against the system's poppler; rerun after poppler changes
	sh scripts/build-epdfinfo.sh

# make test runs in an empty temporary HOME, so no test can write to the real one
# (D-104); REAL_HOME=1 runs in yours, as a hand run of the test files does.
REAL_HOME ?=
ifeq ($(REAL_HOME),)
# Stops the run unless HOME really is another directory: `~USER' is found through
# the user database, whatever HOME says.
HOME_CHECK = --eval "(when (file-equal-p \"~\" (concat \"~\" (user-login-name))) \
	(error \"make test: HOME is the real home, %s; it should be a temporary directory (D-104)\" \
	(expand-file-name \"~\")))"
endif
# A missing grammar fails its tests instead of asking to install it on stdin.
# The test HOME has no `//': macOS's TMPDIR ends in `/', and kpathsea reads `//' in a
# HOME-relative path as a recursive search of everything under TMPDIR (T-135).
ERT = $(EMACS) -Q --batch $(HOME_CHECK) -L scripts -L lisp -L test \
	--eval "(setq treesit-auto-install-grammar 'never)" \
	$(foreach f,$(sort $(wildcard test/*-test.el)),\
		--eval "(require '$(basename $(notdir $(f))))") \
	-f ert-run-tests-batch-and-exit

# SIGPIPE ignored as the shipped, graphical Emacs sets it at startup: batch Emacs keeps
# the default and dies (exit 141) when a write meets a server that closed its input;
# ignored, the write is an error, as in the shipped profile (T-137).  No debuginfod: a
# test never waits on the network for system libraries' debug info (T-140, D-197).
# TMPDIR is a second directory removed at exit: a clangd killed with its test Emacs
# leaves its `preamble-*.pch' there, not in the system's TMPDIR (rule 35 of the standard).
# Stdin is /dev/null: a prompt in a test fails at once instead of waiting (C-11).
test: ## ERT in a temporary HOME; REAL_HOME=1 uses yours (run `make packages` first)
ifeq ($(REAL_HOME),)
	@tmp=$${TMPDIR:-/tmp}; \
	home=$$(mktemp -d "$${tmp%/}/emacs-cpp-test-home.XXXXXX") || exit 1; \
	trap 'rm -rf "$$home"' EXIT; trap 'exit 130' INT TERM; \
	tmpdir=$$(mktemp -d "$${tmp%/}/emacs-cpp-test-tmp.XXXXXX") || exit 1; \
	trap 'rm -rf "$$home" "$$tmpdir"' EXIT; \
	echo "make test: HOME=$$home TMPDIR=$$tmpdir"; trap '' PIPE; unset DEBUGINFOD_URLS; \
	HOME="$$home" TMPDIR="$$tmpdir" $(ERT) </dev/null
else
	trap '' PIPE; unset DEBUGINFOD_URLS; $(ERT) </dev/null
endif

# The tests that need pages drawn, in a graphical Emacs (batch Emacs draws nothing; D-199).
# --chdir: on the Mac a graphical Emacs whose stdin is not a tty starts in HOME.
test-gui: ## ERT needing a display: a window opens, do not touch it (run `make epdfinfo` first)
	@tmp=$${TMPDIR:-/tmp}; \
	home=$$(mktemp -d "$${tmp%/}/emacs-cpp-test-home.XXXXXX") || exit 1; \
	trap 'rm -rf "$$home"' EXIT; trap 'exit 130' INT TERM; \
	echo "make test-gui: HOME=$$home"; unset DEBUGINFOD_URLS; \
	HOME="$$home" EMACS_CPP_GUI_TEST_LOG="$$home/test-gui.log" \
		$(EMACS) --chdir="$(CURDIR)" -Q -L scripts -L lisp -L test -L test/gui \
		-l gui-test-run </dev/null; code=$$?; \
	if [ -f "$$home/test-gui.log" ]; then cat "$$home/test-gui.log"; \
	else echo "make test-gui: no log: Emacs did not start graphically"; [ "$$code" -ne 0 ] || code=2; fi; \
	exit "$$code"

# The patched clangd at the release the PKGBUILD pins, self-contained (D-207). Arch:
# build-arch.sh, makepkg with MAKEPKG_FLAGS (-si installs). macOS: build-macos.sh, to
# packaging/clangd-index-nav/src/install; `make clangd-install` copies it to /opt (D-240).
MAKEPKG_FLAGS ?=
clangd: ## build the patched clangd (packaging/clangd-index-nav); Arch: MAKEPKG_FLAGS=-si installs
	@case "$$(uname -s)" in \
	Linux) sh packaging/clangd-index-nav/build-arch.sh $(MAKEPKG_FLAGS) ;; \
	Darwin) packaging/clangd-index-nav/build-macos.sh ;; \
	*) echo "make clangd: neither Linux nor macOS" >&2; exit 1 ;; \
	esac

# macOS: build-macos.sh's build to /opt/clangd-index-nav, root's (D-240, T-219): says what
# it copies where, asks, then copies through sudo. Arch: pacman installs the package.
clangd-install: ## macOS: copy the patched clangd build to /opt/clangd-index-nav through sudo (asks first)
	@case "$$(uname -s)" in \
	Darwin) sh packaging/clangd-index-nav/install-macos.sh --check \
		&& printf 'Go on? [y/N] ' && read -r answer && [ "$$answer" = y ] \
		&& sudo sh packaging/clangd-index-nav/install-macos.sh \
		|| { echo "make clangd-install: stopped" >&2; exit 1; } ;; \
	Linux) echo "make clangd-install: on Arch pacman installs it: make clangd MAKEPKG_FLAGS=-si" >&2; exit 1 ;; \
	*) echo "make clangd-install: neither Linux nor macOS" >&2; exit 1 ;; \
	esac

# A library's offline index for clangd into indexes/ (D-130, D-133): `make
# library-index LIBRARY=dealii`; needs clangd-indexer of the patched clangd.
LIBRARY ?=
library-index: ## build LIBRARY's (dealii) offline index for clangd into indexes/
	sh scripts/build-library-index.sh $(LIBRARY)

# The local MacPorts ports (ty, D-180) from a root-owned copy (D-181): shows the
# Portfiles, asks, then copies, indexes, edits sources.conf once and installs.
macos-ports: ## macOS: install or upgrade packaging/macports's ports through sudo (asks first)
	sh scripts/install-macos-ports.sh

# Sources of a version the PKGBUILDs no longer build (rule 35 of the standard).
leftovers-check: ## fail when packaging/ holds sources of a version no PKGBUILD builds; read-only
	sh scripts/check-leftovers.sh
