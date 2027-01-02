.PHONY: test coverage clean install-deps install-luaunit install-job help

# ---------------------------------------------------------------------------
# Passing Make variables to headless nvim: use the environment, not a
# POSIX-style inline prefix.
#
#   COVERAGE=1 nvim ...        <-- broken on Windows
#
# `VAR=value cmd` is shell syntax. On Windows make hands the recipe line to
# cmd.exe, which takes `COVERAGE=1 nvim ...` as the name of a single program to
# run, so `make coverage` would die with "not recognized as an internal or
# external command".
#
# GNU Make's `export` directive puts the variable straight into the child
# process environment, independent of the shell (cmd.exe, sh, PowerShell, ...),
# so the recipe stays a single plain command on every platform.
#
# COVERAGE in particular must already be in the environment when
# test/minimal_init.lua is sourced (luacov has to hook before any plugin source
# loads), so it cannot be passed with a `-c "lua vim.env.COVERAGE = ..."` line
# either - that runs after the init file.
# ---------------------------------------------------------------------------
export COVERAGE
export COV_THRESHOLD

# Default target
help:
	@echo "Available targets:"
	@echo "  test            - Run all tests (or specific tests with PATTERN=...)"
	@echo "  coverage        - Run tests with luacov and report line coverage"
	@echo "  clean           - Clean test cache files"
	@echo "  install-deps    - Download all test dependencies"
	@echo "  install-luaunit - Download luaunit test framework"
	@echo "  install-job     - Download job.nvim mock module"
	@echo ""
	@echo "Examples:"
	@echo "  make test                               # Run all tests"
	@echo "  make test PATTERN=setup                 # Match test/**/*setup*_spec.lua"
	@echo "  make test PATTERN=example               # Match test/**/*example*_spec.lua"
	@echo "  make test PATTERN=test/example_spec.lua  # Full path"
	@echo "  make coverage                           # Run tests and report coverage"
	@echo "  make coverage COV_THRESHOLD=80          # Fail when coverage < 80%"

# Install all test dependencies (cross-platform, uses Lua).
# -u NONE, not test/minimal_init.lua: the installer only needs vim.fn, and
# sourcing the test init would load the plugin and, under `make coverage`,
# enable the luacov hook *before* luacov is on disk - printing a misleading
# "[WARN] luacov not available" on every first run.
install-deps:
	@nvim --headless -u NONE -c "lua dofile('test/install_deps.lua')" -c "qa!"

# Aliases for individual dependency install (same cross-platform Lua script)
install-luaunit: install-deps
install-job: install-deps

# Run tests with nvim headless
# Supports PATTERN parameter to run specific test file(s)
# Examples:
#   make test PATTERN=test/example_spec.lua
#   make test PATTERN=setup  (shorthand for test/**/*setup*_spec.lua)
test: install-deps
	@echo "Running tests with nvim --headless..."
	@nvim --headless -u test/minimal_init.lua \
		-c "lua _G.TEST_PATTERN = '$(PATTERN)'" \
		-c "lua dofile('test/run.lua')" \
		-c "qa!"

# Run tests with line coverage (luacov) and report the result.
# COVERAGE=1 enables luacov in test/minimal_init.lua; the report step parses
# luacov.stats.out. Report-only by default, enforce a threshold with
# COV_THRESHOLD=<n> (overall % across lua/record-screen/**).
#
# COVERAGE=1 is a target-specific *exported* variable, so it reaches nvim
# through its environment on every platform (cmd.exe included) instead of the
# POSIX-only `COVERAGE=1 nvim ...` prefix. It must be available before
# test/minimal_init.lua is sourced, so a `-c "lua ..."` line would be too late.
coverage: export COVERAGE := 1
coverage: install-deps
	@echo "Running tests with coverage..."
	@rm -f luacov.stats.out luacov.report.out coverage.log
	@nvim --headless -u test/minimal_init.lua \
		-c "lua _G.TEST_PATTERN = '$(PATTERN)'" \
		-c "lua dofile('test/run.lua')" \
		-c "qa!"
	@nvim --headless -u test/minimal_init.lua \
		-c "lua dofile('test/coverage_report.lua')" \
		-c "qa!" > coverage.log 2>&1 \
		|| { cat coverage.log; exit 1; }
	@cat coverage.log

# Clean generated files
clean:
	@echo "Cleaning up..."
	@rm -rf test/*.lua~
	@rm -rf test/*.out
	@rm -rf luacov.stats.out luacov.report.out coverage.log
	@rm -rf *.swp
	@rm -rf /tmp/record_screen_nvim_test_* 2>/dev/null || true

