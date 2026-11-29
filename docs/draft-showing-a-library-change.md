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
Run them inside context-manager's dev shell (`nix develop`), from a scratch folder that is yours (a task's workspace);
`<library>` is the path of the store, `<change>` the template's folder in this checkout, `<scratch>` a new folder.

1. Copy the store: `cp -r <library> <scratch>/library`. Reading it is all that is done to the real one.
2. Put the change over the copy's fragments, then commit it there:
   `rm -rf <scratch>/library/local/fragments/<template> && cp -r <change> <scratch>/library/local/fragments/<template>`,
   then `git -C <scratch>/library add -A` and `git -C <scratch>/library commit -m overlay` (with a user name and email
   given by `-c user.name=… -c user.email=…`, so no configuration of yours is read or changed).
3. Make a project to look from, with its own home: `mkdir <scratch>/project <scratch>/home`, then
   `git init <scratch>/project`.
4. Point ctxm at the copy and the scratch home, for the commands below only:
   `export HOME=<scratch>/home CTXM_LIBRARY=<scratch>/library` (and `unset XDG_DATA_HOME XDG_CONFIG_HOME`), then
   `cd <scratch>/project`.
5. Draft the template at the commit just made: `ctxm draft add <template> --commit "$(git -C <scratch>/library rev-parse HEAD)"`.
   A template never released is refused without `--commit`.
6. Look: `ctxm draft show` lists what applying would write; `ctxm draft show <file>` shows one file with each line
   marked by where it comes from; `ctxm draft show --out <scratch>/out` writes the files into a new folder.

Nothing is written in the project but its `.ctxm/` draft folder, and the real library, config and home are never
named, so they are never touched. Delete `<scratch>` when done.

## Which change is shown
Only what the commit holds. A file changed after step 2 is not shown until step 2 is run again and the draft is
added again at the new commit. The store's own history is not part of the copy's result: a commit of the copy is a
probe, never published; publishing a template to the store is a separate step of the owner's (or main's).
