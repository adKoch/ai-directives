# shellcheck shell=bash
# How the collector runs its rules. The rules are jq definitions in modules beside this file, pure: they read their
# input and their arguments and write nothing. jq 1.8 cannot let one module include another, so the modules a filter
# needs are joined into one program, in the order given: a module comes after the ones it needs. The comparison
# (scripts/compare/program.sh) runs its modules of two folders through the same `modules_jq`.

# Runs jq on a filter that calls the definitions of the named modules of this folder; the jq options and files follow.
#   metrics_jq "format facts" 'transcript_facts' --null-input --raw-input <file>
metrics_jq() {
  local modules=$1 filter=$2 module paths=()
  shift 2
  for module in $modules; do
    paths+=("$METRICS_SCRIPTS/$module")
  done
  modules_jq "$filter" "${paths[@]}" -- "$@"
}

# Runs jq on a filter that calls the definitions of the modules given, each a path without its `.jq`, in that order;
# the jq options and files follow `--`. Fails without running jq when a module cannot be read.
#   modules_jq 'transcript_facts' <folder>/format <folder>/facts -- --null-input --raw-input <file>
modules_jq() {
  local filter=$1 paths=() program
  shift
  while (($# > 0)) && [[ $1 != -- ]]; do
    paths+=("$1")
    shift
  done
  shift
  program="$(joined_modules "${paths[@]}")" || return 1
  jq "$program"$'\n'"$filter" "$@"
}

# Prints the text of the modules, each a path without its `.jq`, in that order; fails at the first that cannot be read.
joined_modules() {
  local module text
  for module in "$@"; do
    text="$(<"$module.jq")" || return 1
    printf '%s\n' "$text"
  done
}
