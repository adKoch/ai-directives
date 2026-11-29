#!/usr/bin/env bash
# The lint step of scripts/check.sh: shellcheck on every shell file under the folders that hold the library's own
# scripts and tests and every template's files (ctxm/); then agents-base's CLAUDE.md names the tools the collector
# requires; then no test file gives an assertion a command's output; then no file of the library holds a character a
# reader cannot see as it is (hidden-characters.sh). A sourced file is followed from the folder of the file that
# sources it.
# shellcheck source=../common.sh
source "$(dirname "${BASH_SOURCE[0]}")/../common.sh"
# shellcheck source=../test-files.sh
source "$REPO_ROOT/scripts/lib/test-files.sh"
# shellcheck source=../hidden-characters.sh
source "$REPO_ROOT/scripts/lib/hidden-characters.sh"

readonly SHELL_FOLDERS=(scripts tests ctxm)
readonly COLLECTOR_TOOLS_FILE=ctxm/agents-base/.claude/scripts/metrics/tools.sh
readonly COLLECTOR_TOOL_LINE_FILE=ctxm/agents-base/CLAUDE.md
# The mark that sets code off in Markdown, written by its code so that no quoting of it is needed.
readonly CODE_MARK=$'\x60'
# An assertion given `$(…)` on its line; testing.sh says why that form passes when its command fails.
readonly OUTPUT_IN_ASSERTION='(^|[^a-z_])assert_[a-z_]+ .*\$\('

main() {
  local shell_files test_files checked_files
  mapfile -t shell_files < <(found_shell_files)
  ((${#shell_files[@]} > 0)) || die "no shell file found under: ${SHELL_FOLDERS[*]}"
  shellcheck --external-sources --source-path=SCRIPTDIR "${shell_files[@]}"
  require_the_tool_line_to_match_the_collector
  mapfile -t test_files < <(found_test_files)
  require_assertions_run_their_commands "${test_files[@]}"
  mapfile -d '' -t checked_files < <(files_of_the_library "$REPO_ROOT")
  require_no_hidden_characters "${checked_files[@]}"
  printf '%s shell files pass shellcheck; %s test files give no assertion a command output;' \
    "${#shell_files[@]}" "${#test_files[@]}"
  printf ' %s files hold no hidden character\n' "${#checked_files[@]}"
}

# Ends the step when the collector tool line of agents-base's CLAUDE.md and the collector's REQUIRED_TOOLS differ: a
# project reads the line to know what its toolchain must provide, the collector checks the list.
require_the_tool_line_to_match_the_collector() {
  local line required
  line="$(tools_named_in_the_tool_line)"
  required="$(tools_the_collector_requires)"
  [[ "$line" == "$required" ]] || die "$COLLECTOR_TOOL_LINE_FILE names the collector tools: ${line//$'\n'/ };" \
    "$COLLECTOR_TOOLS_FILE requires: ${required//$'\n'/ }; make them the same"
}

# Prints the tools the line of CLAUDE.md that starts "The collector needs" names in code marks, but bash (whose version
# the collector checks apart), sorted, one a line.
tools_named_in_the_tool_line() {
  { grep -m1 -- "^- The collector needs" "$REPO_ROOT/$COLLECTOR_TOOL_LINE_FILE" || true; } |
    { grep -o "${CODE_MARK}[a-z]*${CODE_MARK}" || true; } | tr -d "$CODE_MARK" | { grep -vx bash || true; } | sort
}

# Prints REQUIRED_TOOLS of the collector (read in a shell of its own: the file defines functions of common.sh's names),
# sorted, one a line.
tools_the_collector_requires() {
  bash -c 'source "$1"; printf "%s\n" "${REQUIRED_TOOLS[@]}"' _ "$REPO_ROOT/$COLLECTOR_TOOLS_FILE" | sort
}

found_shell_files() {
  local folder files=()
  shopt -s globstar nullglob dotglob
  for folder in "${SHELL_FOLDERS[@]}"; do
    files+=("$REPO_ROOT/$folder"/**/*.sh)
  done
  ((${#files[@]} == 0)) || printf '%s\n' "${files[@]}"
}

# Ends the step naming each line of the test files (from the library's root) that gives an assertion `$(…)`.
require_assertions_run_their_commands() {
  local file number line found=()
  for file in "$@"; do
    number=0
    while IFS= read -r line; do
      number=$((number + 1))
      [[ ! "$line" =~ $OUTPUT_IN_ASSERTION ]] || found+=("$file:$number")
    done <"$REPO_ROOT/$file"
  done
  ((${#found[@]} == 0)) || die "an assertion is given a command's output at ${found[*]};" \
    "use assert_prints <expected> <command> (tests/metrics/support/testing.sh)"
}

# Ends the step naming each file given whose name or content holds a hidden character (scripts/lib/characters.jq
# says which); none given is a step that checked nothing.
require_no_hidden_characters() {
  local found
  (($# > 0)) || die "no file of the library found to check for hidden characters"
  found="$(names_with_hidden_characters "$@")"
  [[ -z "$found" ]] || die "hidden characters (scripts/lib/characters.jq) in the names of: ${found//$'\n'/ };" \
    "rename them"
  found="$(files_with_hidden_characters "$@")"
  [[ -z "$found" ]] || die "hidden characters (scripts/lib/characters.jq) in: ${found//$'\n'/ }; remove them"
}

main
