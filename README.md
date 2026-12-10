# Shared Git hooks

Small Git hooks and helpers shared across my repositories. Install one or more variants in a single Git pre-commit hook.

## Projects

### dprint

| File | Use |
| --- | --- |
| [`dprint-pre-commit.sh`](dprint-pre-commit.sh) | Add staged formatting to an existing pre-commit hook. |
| [`git-hooks/pre-commit.dprint`](git-hooks/pre-commit.dprint) | Use as the complete pre-commit hook for dprint. |

The helper uses the target repository's staged dprint configuration and files. It formats and checks a temporary checkout of the Git index, then applies the resulting patch to the index. It also updates the working tree when the patch applies cleanly. If a working-tree edit overlaps the patch, the commit still uses the formatted staged version and the working tree keeps the edit.

The helper deletes its temporary checkout on exit and handles `HUP`, `INT`, and `TERM`. It disables incremental caching for the temporary checkout and reuses dprint's normal plugin cache.

For a path-only commit (`git commit -- <path>`), the helper also updates the pending checkout index so it agrees with the formatted commit. If Git is using an alternate index and the helper cannot match the pending index, stage the selected files and commit without path arguments.

#### Install the standalone hook

Have Git, a POSIX shell (Git Bash on Windows), and a version of dprint that supports `--staged` and `--incremental=false` on `PATH`. From inside the target repository, run the installer from a checkout of this project:

```sh
/path/to/pre-commit/scripts/install.sh --variant=dprint
```

On Windows, use PowerShell with Git for Windows installed:

```powershell
& 'C:\path\to\pre-commit\scripts\install.ps1' --variant dprint
```

`dprint` is the default variant. Run the installer with `--help` to see usage. It installs the hook in Git's active hooks directory and reports any conflicting files there. The hook uses the helper from `deps/dprint-pre-commit` when available. Otherwise, the installer puts a copy alongside the hook.

#### Add dprint to an existing hook

From the root of the target repository:

```sh
git submodule add https://github.com/zfogg/pre-commit.git deps/dprint-pre-commit
```

Add the following to your pre-commit hook and let a nonzero exit status stop the commit:

```sh
sh deps/dprint-pre-commit/dprint-pre-commit.sh || exit $?
```

Initialize the submodule in existing checkouts with `git submodule update --init -- deps/dprint-pre-commit`. New clones can use `git clone --recurse-submodules`.

## Raplace

The `raplace` variant runs `raplace hook --check-staged`. Stage the generated files along with their templates and config. A missing or stale output stops the commit. Raplace reads the staged versions, so an unstaged fix does not satisfy the check.

Install Raplace on PATH. Set `RAPLACE_STAGED_OUTPUT` to the repository-relative directory containing tracked outputs (the default is the repository root). Projects with a mix of tracked snapshots and build-only outputs can provide `scripts/check-raplace-staged.sh` to compare their own tracked snapshot set. The script runs from the repository root and must return nonzero when the staged outputs are stale.

## Combine variants

Run from inside the repository that owns the hook.

```sh
# Format the index first, then check the generated snapshots that will be committed.
sh deps/dprint-pre-commit/scripts/install.sh --variant dprint,raplace

# Repeated flags work too. Variants run in the order you list them.
sh deps/dprint-pre-commit/scripts/install.sh --variant dprint --variant raplace
```

```powershell
& .\deps\dprint-pre-commit\scripts\install.ps1 --variant dprint,raplace
```

The installer honors `core.hooksPath`. Repeating an installation with the same variants and source files leaves the installed files untouched. You can change the variants on a managed hook by rerunning the installer. Use `--force` to replace a hook from another installer after saving any local checks you want to keep. The dispatcher stops on the first failed check. If all variants pass, it runs `scripts/pre-commit-local.sh` when present.
