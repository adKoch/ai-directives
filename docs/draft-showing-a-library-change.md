# Showing an uncommitted change to a template, before it is stored

`ctxm draft show` reads a template from a library commit, never from a working folder, and the library the owner's
ctxm reads (its store) is laid out differently from this repository. So a change here cannot be shown as it stands,
and the owner's own library is never to be written to for a look. This page shows the change in a throwaway copy of
the store, made in a new folder; its checks stop it, before anything is written, when the copy could reach back into
the store.

## The two layouts
| This repository | The store |
|---|---|
| `ctxm/<template>/<files>` | `local/fragments/<template>/<files>` (the same files, without the `ctxm/` folder) |
| (the entries are listed in the store only) | `local/templates/<template>/template.toml` |

A change to the files of a template is the same files in the store's `local/fragments/<template>/`. A change to
which files the template has, their targets or merge types is a change to the store's `template.toml`, which this
repository does not hold: that is the owner's, through the template commands, and this page does not show it.

## Who follows it
Step 6 runs `ctxm draft add`, which the ctxm template reserves for main (`ctxm/ctxm/CLAUDE.md`), a scratch project
being no exception. Main runs it; any role may run the other steps, `draft show` included, in a task of its own.

## Steps
Each command below is whole in itself: it names its folders (`git` through `GIT_DIR` and `GIT_WORK_TREE`, `ctxm -C`)
and starts from an empty environment (`env -i`) that it fills with what it needs. Nothing rests on an `export`, a
`cd` or a variable of yours (`HOME`, `XDG_*`, `GIT_*`, `CTXM_*`), so it means the same when every command runs in a
shell of its own, as an agent's do.

The `mkdir`, `cp`, `rm`, `find`, `test` and `git` commands are the toolchain's: run them in context-manager's dev
shell, either in one `nix develop <context-manager>` or each as `nix develop <context-manager> -c bash -c '<command>'`
(the single quotes keep `$PATH` for the dev shell to expand). `ctxm` is the one installed for the user, outside the
flake; its command finds it on the same `PATH`.
- `<scratch>`: an absolute folder that does not exist yet, made by step 1 for this alone and deleted after. Never a
  task's shared workspace itself (other agents keep their files there); a new folder inside one serves, such as
  `<workspace>/draft-show`. A relative path would resolve against whatever folder each command starts in.
- `<store>`: the absolute path of the store, the library the owner's ctxm reads (not this repository). Every command
  that opens it names it first on stderr: `ctxm templates` begins with `library: "<store>" (environment|config|default)`
  (context-manager's `docs/cli.md`, "Where the library is"). It only reads. The path may end in a symbolic link;
  step 1 copies what it points to.
- `<template>`: the template's name as `ctxm templates` lists it; `<change>`: the absolute path of its folder in this
  checkout, `ctxm/<template>`.

1. Make the folders, then copy the store's content into the new `library` folder:
   `mkdir <scratch>`, then `mkdir <scratch>/library <scratch>/home <scratch>/project`, then
   `cp -R <store>/. <scratch>/library`.
   The first `mkdir` fails when `<scratch>` exists already: stop there. The `/.` makes `cp` copy what is inside the store,
   through a link if `<store>` is one, into a folder `mkdir` made, so `<scratch>/library` is never a link itself.
   Reading the store is all that is done to it.
2. Check that the copy cannot reach the store, before anything writes in it:
   `find <scratch>/library -type l -print -quit` prints nothing (no symbolic link in the copy, the copy included), and
   `test -d <scratch>/library/.git && test ! -e <scratch>/library/.git/commondir && echo own` prints `own` (its git
   folder is its own, not a pointer to the store's). On any other output, stop and delete `<scratch>`: this page does
   not cover a store that holds a link or is a linked worktree.
3. Put the change over the copy's fragments:
   `rm -rf <scratch>/library/local/fragments/<template>`, then
   `mkdir -p <scratch>/library/local/fragments/<template>`, then
   `cp -R <change>/. <scratch>/library/local/fragments/<template>`.
4. Make a project to look from, with no hook templates:
   `env -i PATH="$PATH" HOME=<scratch>/home GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null git init --template= <scratch>/project`.
5. Commit the change in the copy, with git reading no configuration, ignore or attributes file of yours, looking for
   no repository but the copy's, and running no hook:
   `env -i PATH="$PATH" HOME=<scratch>/home GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_DIR=<scratch>/library/.git GIT_WORK_TREE=<scratch>/library git add -A`, then
   `env -i PATH="$PATH" HOME=<scratch>/home GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_DIR=<scratch>/library/.git GIT_WORK_TREE=<scratch>/library git -c core.hooksPath=/dev/null -c commit.gpgsign=false -c user.name=overlay -c user.email=overlay@invalid commit -m overlay`.
   Named `GIT_DIR` and `GIT_WORK_TREE` make git use the copy and nothing above it, also when the copy is wrong. The
   copy's own `.git/config`, `.git/info/exclude` and `.gitignore` files are the store's and still read, as in the
   store; the `-c` options win over that config. If git says there is nothing to commit, the change equals the
   store: there is nothing to show, so stop here.
6. Note the commit:
   `env -i PATH="$PATH" HOME=<scratch>/home GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_DIR=<scratch>/library/.git git rev-parse HEAD`
   prints `<commit>`.
7. Draft the template at that commit, with ctxm pointed at the copy, the scratch home and the scratch project (main
   only, see "Who follows it"):
   `env -i PATH="$PATH" HOME=<scratch>/home CTXM_LIBRARY=<scratch>/library ctxm -C <scratch>/project draft add <template> --commit <commit>`.
   Its first line on stderr must read `library: "<scratch>/library" (environment)`; any other library means the
   environment did not reach ctxm. A template never released is refused without `--commit`.
8. Look; each command reads only, but its first line on stderr must again read `library: "<scratch>/library"
   (environment)`, or what it shows is not the change:
   - what applying would write:
     `env -i PATH="$PATH" HOME=<scratch>/home CTXM_LIBRARY=<scratch>/library ctxm -C <scratch>/project draft show`;
   - one file, each line marked by where it comes from:
     `env -i PATH="$PATH" HOME=<scratch>/home CTXM_LIBRARY=<scratch>/library ctxm -C <scratch>/project draft show <file>`;
   - the files, written into a new folder:
     `env -i PATH="$PATH" HOME=<scratch>/home CTXM_LIBRARY=<scratch>/library ctxm -C <scratch>/project draft show --out <scratch>/out`.
9. Delete the scratch folder: `rm -rf <scratch>`.

Written: the copy, its commit, the scratch project with its `.ctxm/` draft folder and the `out` folder, all under
`<scratch>`. Every command that writes names a path under `<scratch>` and nothing else, and step 2 stops before the
first write when the copy holds a way back into the store. A command given without its `env -i …`, its `GIT_DIR` or
its `-C` acts on your own environment, repository or project instead. Not covered: a command the store's own
`.git/config` sets up (a filter, an fsmonitor) runs in the copy as it would in the store.

## Which change is shown
Only what the commit holds. A file changed after step 5 is not shown until steps 3 and 5 are run again and the draft
is added again at the new commit. The store's own history is not part of the copy's result: a commit of the copy is a
probe, never published; publishing a template to the store is a separate step of the owner's (or main's).
