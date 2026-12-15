# Ferra Git

A Git client implemented in [Ferra](https://github.com/ferra-lang/ferra), with no shell dependency on the host `git` executable.

Ferra Git reads and writes standard Git repositories and provides the core workflow needed to initialize repositories, stage changes, create commits, inspect history, manage branches, and communicate with HTTP remotes.

## Features

- Repository initialization, staging, status, commits, and history.
- Branch creation, deletion, and checkout.
- Loose-object read/write support and packfile reading.
- Smart HTTP clone, fetch, and push.
- Interoperability with repositories created by standard Git.
- A reusable library plus the `ferra-git` command-line application.

## Build and test

```sh
ferra build
ferra test
```

The command-line binary is written to `target/ferra-git`. On Unix-like systems, run the interoperability gate with:

```sh
sh tests/interop.sh
```

## Commands

```text
ferra-git init [dir]
ferra-git add <path>...
ferra-git status [--porcelain]
ferra-git commit -m <message>
ferra-git log [-n N] [--oneline]
ferra-git branch [name] [-d name]
ferra-git checkout [-f] [-b] <branch|commit>
ferra-git clone <url> [dir]
ferra-git fetch [url]
ferra-git push [url] [branch]
ferra-git hash-object [-w] <file>
ferra-git cat-file -p <object>
ferra-git rev-parse <ref>
ferra-git config user.name|user.email [value]
```

## Current limitations

- HTTPS transport is not wired yet; plain HTTP remotes are supported.
- Merge, rebase, stash, shallow clone, and tag creation are not implemented.
- Short object IDs and revision expressions such as `HEAD~1` are not supported.
- Writing uses loose objects; packfiles are supported for reading.
- `.gitignore` support is limited to the repository root and excludes negation and `**` rules.

## License

See [LICENSE](LICENSE).
