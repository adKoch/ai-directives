#!/usr/bin/env bash
# The lint step end to end (scripts/lib/steps/lint.sh), run on a small copy of the library: it passes a clean copy,
# and fails naming the file when one holds a hidden character or a name does, when a shell file without the .sh
# suffix fails shellcheck, and when the collector tool line of agents-base's CLAUDE.md and the collector's
# REQUIRED_TOOLS differ or either is missing.
# shellcheck source=../../../tests/metrics/support/testing.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../../tests/metrics/support/testing.sh"

readonly TOOL_LINE_FILE=ctxm/agents-base/CLAUDE.md
readonly COLLECTOR_TOOLS_FILE=ctxm/agents-base/.claude/scripts/metrics/tools.sh
# The files the lint step needs to run in a copy: itself, what it sources, the character rules, the ignore list and the
# two files its tool-line check compares.
readonly LINT_FILES=(
  .gitignore
  "$COLLECTOR_TOOLS_FILE"
  "$TOOL_LINE_FILE"
  scripts/lib/budget.sh
  scripts/lib/characters.jq
  scripts/lib/common.sh
  scripts/lib/hidden-characters.sh
  scripts/lib/steps/lint.sh
  scripts/lib/test-files.sh
  scripts/lib/tools.sh
)
# The right-to-left override U+202E, made from its bytes when the test runs, so this file holds none.
TURN_AROUND="$(printf '\342\200\256')"
readonly TURN_AROUND

# Copies the lint step's files into ./library, a checkout of its own that git knows nothing of yet: the step lists
# the files that are not ignored, tracked or not.
copy_the_lint_step() {
  local file
  for file in "${LINT_FILES[@]}"; do
    mkdir -p "$(dirname "library/$file")"
    cp "$REPO_ROOT/$file" "library/$file"
  done
  git init --quiet library
}

# Runs the copy's lint step; leaves ./stdout, ./stderr and the exit status in ./status.
lint_the_copy() {
  local status=0
  bash library/scripts/lib/steps/lint.sh >stdout 2>stderr || status=$?
  printf '%s\n' "$status" >status
}

# catches: a lint step that passes a file or a name with a hidden character, because the step's own wiring (the file
# list, the order of its checks, its exit) lost what the scan's own tests show it finds.
test_the_lint_step_fails_on_a_planted_hidden_character_and_a_hidden_name_and_passes_without() {
  copy_the_lint_step
  lint_the_copy
  assert_prints 0 cat status
  printf 'synthetic%stext\n' "$TURN_AROUND" >library/planted.md
  lint_the_copy
  assert_prints 1 cat status
  assert_prints "error: hidden characters (scripts/lib/characters.jq) in: $PWD/library/planted.md; remove them" \
    cat stderr
  rm library/planted.md
  printf 'synthetic text\n' >"library/planted${TURN_AROUND}.md"
  lint_the_copy
  assert_prints 1 cat status
  assert_prints "error: hidden characters (scripts/lib/characters.jq) in the names of:\
 $PWD/library/planted%E2%80%AE.md; rename them" cat stderr
}

# catches: a collector tool line in agents-base's CLAUDE.md that nothing keeps in step with the collector's
# REQUIRED_TOOLS, so a project is told to provide less (or more) than the collector refuses without.
test_the_lint_step_fails_when_the_tool_line_and_the_required_tools_differ() {
  copy_the_lint_step
  write_the_collector_tools git wc
  write_the_tool_line <<'LINE'
- The collector needs `bash` 4.4 or later, `git` and `sort` from the toolchain.
LINE
  lint_the_copy
  assert_prints 1 cat status
  assert_prints "error: $TOOL_LINE_FILE names the collector tools: bash git sort;\
 $COLLECTOR_TOOLS_FILE requires: bash git wc; make them the same" cat stderr
}

# catches: a tool line read to its first line only, so a differing tool on its continuation line passes.
test_the_lint_step_reads_the_continuation_line_of_the_tool_line() {
  copy_the_lint_step
  write_the_collector_tools git wc
  write_the_tool_line <<'LINE'
- The collector needs `bash` 4.4 or later, `git`
  and `sort` from the toolchain.
LINE
  lint_the_copy
  assert_prints 1 cat status
  assert_prints "error: $TOOL_LINE_FILE names the collector tools: bash git sort;\
 $COLLECTOR_TOOLS_FILE requires: bash git wc; make them the same" cat stderr
}

# catches: a tool whose name holds a digit left out of the names the tool line gives, so the two lists differ.
test_the_lint_step_passes_a_tool_name_with_a_digit() {
  copy_the_lint_step
  write_the_collector_tools git sha256sum
  write_the_tool_line <<'LINE'
- The collector needs `bash` 4.4 or later, `git` and `sha256sum` from the toolchain.
LINE
  lint_the_copy
  assert_prints 0 cat status
}

# catches: a tool line that names its tools without code marks, reported as an empty list to make the same.
test_the_lint_step_says_when_the_tool_line_names_no_tool_in_code_marks() {
  copy_the_lint_step
  write_the_collector_tools git
  write_the_tool_line <<'LINE'
- The collector needs bash and git.
LINE
  lint_the_copy
  assert_prints 1 cat status
  assert_prints "error: $TOOL_LINE_FILE names the collector tools: no name in code marks;\
 $COLLECTOR_TOOLS_FILE requires: bash git; make them the same" cat stderr
}

# catches: a reworded or lost tool line that the check reports as two lists to make the same, one of them empty.
test_the_lint_step_fails_naming_the_tool_line_it_looks_for_when_there_is_none() {
  copy_the_lint_step
  printf 'no tool line\n' >"library/$TOOL_LINE_FILE"
  lint_the_copy
  assert_prints 1 cat status
  assert_prints "error: $TOOL_LINE_FILE has no line starting \"- The collector needs\";\
 the tool-line check reads the collector's tools from it" cat stderr
}

# catches: a missing CLAUDE.md reported by the shell's own redirect error and as a line it has not.
test_the_lint_step_names_a_missing_tool_line_file() {
  copy_the_lint_step
  rm "library/$TOOL_LINE_FILE"
  lint_the_copy
  assert_prints 1 cat status
  assert_prints "error: $TOOL_LINE_FILE not found; the tool-line check reads it" cat stderr
}

# catches: a shell hook shipped without the .sh suffix, its #! line spaced or through env -S, that shellcheck never
# reads.
test_the_lint_step_lints_a_shell_file_without_the_suffix() {
  copy_the_lint_step
  mkdir -p library/ctxm/planted
  write_a_script_shellcheck_fails '#! /bin/sh' library/ctxm/planted/spaced
  write_a_script_shellcheck_fails '#!/usr/bin/env -S bash -e' library/ctxm/planted/through-env
  lint_the_copy
  assert_prints 1 cat status
  assert_prints 1 grep -c "^In $PWD/library/ctxm/planted/spaced line 2:" stdout
  assert_prints 1 grep -c "^In $PWD/library/ctxm/planted/through-env line 2:" stdout
}

# Writes a synthetic collector tool list into the copy, so that the test does not change with the real one.
write_the_collector_tools() {
  printf '# shellcheck shell=bash\n# shellcheck disable=SC2034 # read by the lint step\nreadonly REQUIRED_TOOLS=(%s)\n' \
    "$*" >"library/$COLLECTOR_TOOLS_FILE"
}

# Writes a script that starts with the given #! line and whose line 2 shellcheck fails (an unquoted $1).
write_a_script_shellcheck_fails() {
  {
    printf '%s\n' "$1"
    cat <<'SCRIPT'
[ $1 = x ]
SCRIPT
  } >"$2"
}

# Writes its input as the copy's agents-base CLAUDE.md.
write_the_tool_line() {
  cat >"library/$TOOL_LINE_FILE"
}

run_tests
