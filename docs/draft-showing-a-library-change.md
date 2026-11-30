# Showing an uncommitted change to a template, before it is stored

`ctxm draft show` reads a template from a library commit, never from a working folder, and the library the owner's
ctxm reads (its store) is laid out differently from this repository. So a change here cannot be shown as it stands,
and the owner's own library is never to be written to for a look. This page shows the change in a throwaway copy of
the store. It writes only inside the folder you give it, and the project and the store stay as they are.

## The two layouts
| This repository | The store |
|---|---|
| `ctxm/<template>/<files>` | `local/fragments/<template>/<files>` (the same files, without the `ctxm/` folder) |
| (the entries are listed in the store only) | `local/templates/<template>/template.toml` |

A change to the files of a template is the same files in the store's `local/fragments/<template>/`. A change to
which files the template has, their targets or merge types is a change to the store's `template.toml`, which this
repository does not hold: that is the owner's, through the template commands, and this page does not show it.

## Steps
Each command below names its folder (`git -C`, `ctxm -C`) and its environment (`env …`) itself, so it means the same
when every command runs in a shell of its own, as an agent's do: nothing rests on an `export` or a `cd` made before.
Run them inside context-manager's dev shell (`nix develop`); `ctxm` is the one installed for the user.
- `<scratch>`: a new, absolute folder that is yours (a task's workspace). A relative one would resolve against
  whatever folder each command happens to start in.
- `<store>`: the absolute path of the store, the library the owner's ctxm reads (not this repository). Every command
  that opens it names it first on stderr: `ctxm templates` begins with `library: "<store>" (environment|config|default)`
  (context-manager's `docs/cli.md`, "Where the library is"). It only reads.
- `<template>`: the template's name; `<change>`: the absolute path of its folder in this checkout, `ctxm/<template>`.

1. Copy the store: `cp -r <store> <scratch>/library`. Reading it is all that is done to the real one.
2. Put the change over the copy's fragments:
   `rm -rf <scratch>/library/local/fragments/<template>`, then
   `cp -r <change> <scratch>/library/local/fragments/<template>`.
3. Make a home and a project to look from: `mkdir <scratch>/home <scratch>/project`, then
   `git init <scratch>/project`.
4. Commit the change in the copy, with git reading no configuration of yours and running no hook:
   `env HOME=<scratch>/home GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 git -C <scratch>/library add -A`, then
   `env HOME=<scratch>/home GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 git -C <scratch>/library -c core.hooksPath=/dev/null -c commit.gpgsign=false -c user.name=overlay -c user.email=overlay@invalid commit -m overlay`.
   The copy's own `.git/config` is still read; the `-c` options win over it. If git says there is nothing to commit,
   the change equals the store: there is nothing to show, so stop here.
5. Note the commit: `git -C <scratch>/library rev-parse HEAD` prints `<commit>`.
6. Draft the template at that commit, with ctxm pointed at the copy, the scratch home and the scratch project:
   `env -u XDG_DATA_HOME -u XDG_CONFIG_HOME HOME=<scratch>/home CTXM_LIBRARY=<scratch>/library ctxm -C <scratch>/project draft add <template> --commit <commit>`.
   Its first line on stderr must read `library: "<scratch>/library" (environment)`; any other library means the
   environment did not reach ctxm. A template never released is refused without `--commit`.
7. Look, each with the same `env … ctxm -C <scratch>/project` in front as in step 6:
   `draft show` lists what applying would write; `draft show <file>` shows one file with each line marked by where it
   comes from; `draft show --out <scratch>/out` writes the files into a new folder.

Written: the copy, its commit, and the project's `.ctxm/` draft folder, all under `<scratch>`. The real store, config,
home and projects are not named by any command that writes, so they stay as they are as long as each command is
given as written: one without its `env …` or its `-C` acts on the real ones instead. Delete `<scratch>` when done.

## Which change is shown
Only what the commit holds. A file changed after step 4 is not shown until steps 2 and 4 are run again and the draft
is added again at the new commit. The store's own history is not part of the copy's result: a commit of the copy is a
probe, never published; publishing a template to the store is a separate step of the owner's (or main's).
