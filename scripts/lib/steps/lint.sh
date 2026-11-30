#!/usr/bin/env bash
# The lint step of scripts/check.sh: shellcheck on every shell file (named *.sh, or starting with a sh or bash #! line)
# under the folders that hold the library's own scripts and tests and every template's files (ctxm/); then the
# collector tool line of agents-base's CLAUDE.md (the bullet starting "- The collector needs", its continuation lines
# included) names in code marks exactly bash and the collector's REQUIRED_TOOLS; then no test file gives an assertion
# a command's output; then no file of the library holds a character a reader cannot see as it is
# (hidden-characters.sh). A sourced file is followed from the folder of the file that sources it.
# shellcheck source=../common.sh
source "$(dirname "${BASH_SOURCE[0]}")/../common.sh"
# shellcheck source=../test-files.sh
source "$REPO_ROOT/scripts/lib/test-files.sh"
# shellcheck source=../hidden-characters.sh
source "$REPO_ROOT/scripts/lib/hidden-characters.sh"

readonly SHELL_FOLDERS=(scripts tests ctxm)
# The first line of a shell script without the .sh suffix: #!, spaces allowed, then sh or bash from any folder,
# directly or through env (with -S or not).
readonly SHELL_START='^#![[:space:]]*(/[^[:space:]]*/)?(env[[:space:]]+(-S[[:space:]]*)?)?(ba)?sh([[:space:]]|$)'
readonly COLLECTOR_TOOLS_FILE=ctxm/agents-base/.claude/scripts/metrics/tools.sh
readonly COLLECTOR_TOOL_LINE_FILE=ctxm/agents-base/CLAUDE.md
readonly TOOL_LINE_START="- The collector needs"
# The mark that sets code off in Markdown, written by its code so that no quoting of it is needed.
readonly CODE_MARK=$'\x60'
readonly NAME_IN_CODE_MARKS="${CODE_MARK}([^${CODE_MARK}[:space:]]+)${CODE_MARK}"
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

# Prints every regular file under SHELL_FOLDERS named *.sh or starting with a shell's #! line, so that a hook shipped
# without the suffix is linted too.
found_shell_files() {
  local folder file files=()
  shopt -s globstar nullglob dotglob
  for folder in "${SHELL_FOLDERS[@]}"; do
    for file in "$REPO_ROOT/$folder"/**; do
      [[ -f "$file" ]] || continue
      [[ "$file" == *.sh ]] || starts_as_a_shell_script "$file" || continue
      files+=("$file")
    done
  done
  ((${#files[@]} == 0)) || printf '%s\n' "${files[@]}"
}

starts_as_a_shell_script() {
  local first=""
  IFS= read -r first <"$1" || true
  [[ "$first" =~ $SHELL_START ]]
}

# Ends the step when the collector tool line of agents-base's CLAUDE.md and the collector's tools differ: a project
# reads the line to know what its toolchain must provide, the collector checks them (bash, whose version it checks
# apart, and REQUIRED_TOOLS).
require_the_tool_line_to_match_the_collector() {
  local bullet named required shown
  require_the_tool_line_files
  bullet="$(the_tool_line)" || die "$COLLECTOR_TOOL_LINE_FILE has no line starting \"$TOOL_LINE_START\";" \
    "the tool-line check reads the collector's tools from it"
  named="$(names_in_code_marks "$bullet")"
  required="$(tools_the_collector_requires)"
  [[ "$named" != "$required" ]] || return 0
  shown="${named//$'\n'/ }"
  die "$COLLECTOR_TOOL_LINE_FILE names the collector tools: ${shown:-no name in code marks};" \
    "$COLLECTOR_TOOLS_FILE requires: ${required//$'\n'/ }; make them the same"
}

# Ends the step naming whichever of the two files the tool-line check compares is missing.
require_the_tool_line_files() {
  local file
  for file in "$COLLECTOR_TOOLS_FILE" "$COLLECTOR_TOOL_LINE_FILE"; do
    [[ -f "$REPO_ROOT/$file" ]] || die "$file not found; the tool-line check reads it"
  done
}

# Prints the bullet of CLAUDE.md that starts with TOOL_LINE_START, with its indented continuation lines, as one line;
# fails when there is none.
the_tool_line() {
  local text="" line inside=false
  while IFS= read -r line || [[ -n "$line" ]]; do
    if [[ "$line" == "$TOOL_LINE_START"* ]]; then
      inside=true
    elif [[ "$inside" == true && "$line" != "  "* ]]; then
      break
    fi
    [[ "$inside" == false ]] || text+="$line "
  done <"$REPO_ROOT/$COLLECTOR_TOOL_LINE_FILE"
  [[ "$inside" == true ]] && printf '%s\n' "$text"
}

# Prints each name the text sets in code marks, sorted, one a line.
names_in_code_marks() {
  local text=$1
  while [[ "$text" =~ $NAME_IN_CODE_MARKS ]]; do
    printf '%s\n' "${BASH_REMATCH[1]}"
    text="${text#*"${BASH_REMATCH[0]}"}"
  done | sort
}

# Prints bash and REQUIRED_TOOLS of the collector (read in a shell of its own: the file defines functions of
# common.sh's names), sorted, one a line.
tools_the_collector_requires() {
  {
    printf 'bash\n'
    bash -c 'source "$1"; printf "%s\n" "${REQUIRED_TOOLS[@]}"' _ "$REPO_ROOT/$COLLECTOR_TOOLS_FILE"
  } | sort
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
