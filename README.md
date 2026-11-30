> **Deprecated for use.** The templates now live in `~/projects/ctxm-templates` (github.com/adKoch/ctxm-templates). This repository is kept for its history.

# AI Directives

General directives for AI assistants to use as templates across all projects.

## What's Inside

**CLAUDE.md** - Comprehensive guidelines for AI development assistants covering:

- **Core Principles**: Brief documentation, hexagonal architecture, self-explanatory code
- **Development Environment**: no library flake, tools from the caller's toolchain, work through the scripts
- **Clean Code Principles**: Naming, single responsibility, small functions, DRY principle
- **Clean Architecture**: Dependency rule, layered architecture, framework independence

## Purpose

These directives ensure consistent, clean, and maintainable development practices across all projects using AI assistance. Copy and adapt for specific project needs.

## Tools

The library ships no toolchain: `bash`, `jq`, `shellcheck`, `git` and GNU `coreutils` come from the caller's own toolchain, on the `PATH`. `scripts/check.sh`, the library's check (shellcheck on every shell file of the library's scripts, its tests and `ctxm/`, a shell file being one named `*.sh` or starting with a `sh` or `bash` `#!` line; a comparison of the collector tool line of `agents-base`'s `CLAUDE.md`, its continuation lines included, with `bash` and the collector's `REQUIRED_TOOLS`; and a refusal of hidden characters (control, zero-width, bidi, tag and variation characters and bytes that are no UTF-8, `scripts/lib/characters.jq`) in every file and file name; then every test, a skipped one counted in the summary; within 300 seconds; `LIBRARY_BUDGET_SECONDS=<n>` changes that), looks for them first (`timeout` and `sleep` of coreutils among them: the time budget calls both) and, when one is missing, stops with one line naming it and runs nothing. The tests also call `grep`, `sed` and (once) `awk`, which are not in coreutils and which the check does not look for first. Tested with bash 5.3, jq 1.8.2, shellcheck 0.11.0, git 2.54.0 and coreutils 9.11. How its tests are built: `tests/support/README.md` and `tests/metrics/support/README.md`.

`scripts/compare-setups.sh` compares template setups from the roll-ups of projects whose metrics the collector wrote (`docs/compare-setups.md`; the format: `docs/metrics-format.md`); it needs `bash`, `jq` and the coreutils `dirname`, `basename`, `wc`, `timeout` and `sleep`.

To show an uncommitted change to a template as a draft, in a throwaway copy of the store: `docs/draft-showing-a-library-change.md`.
