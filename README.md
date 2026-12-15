# git — a pure-Ferra git client

A git client written entirely in [Ferra](https://github.com/ferra-lang/ferra):
no C, no Rust crates, no shelling out to host git. It reads and
writes real git repositories — host `git log` / `git fsck` accept
what it creates, and it can read repositories packed by host git.

## Commands

```
ferra-git init [dir]
ferra-git add <path>...        # '.' stages everything incl. deletions
ferra-git status [--porcelain]
ferra-git commit -m <message>
ferra-git log [-n N] [--oneline]
ferra-git branch [name] [-d name]
ferra-git checkout [-f] [-b] <branch|commit>
ferra-git clone <url> [dir]    # smart HTTP
ferra-git fetch [url]
ferra-git push [url] [branch]
ferra-git hash-object [-w] <file>
ferra-git cat-file -p <object>
ferra-git rev-parse <ref>
ferra-git config user.name|user.email [value]
```

Build with `ferra build` (binary at `target/ferra-git`), test
with `ferra test`. `tests/interop.sh` runs the host-git
interoperability gate, including clone/fetch/push against a
local `git http-backend` fixture.

## How it works

- Loose objects only on write (zlib stored blocks); packfiles
  are read (`.idx` v2, OFS/REF deltas) and received packs are
  exploded into loose objects.
- Index format v2 with zero stat data (host git re-hashes when
  it needs certainty — correct, slightly slower).
- Smart-HTTP protocol v0 with side-band-64k, pkt-lines,
  chunked responses, redirects and URL-userinfo Basic auth.
- Push sends a delta-free pack of everything reachable from
  the branch tip.

## Limits (honest list)

- **HTTPS remotes are not supported yet.** The `https` feature
  (tls + dns packages) is declared in `ferra.toml`, but the TLS
  wiring is pending; `https://` URLs fail with a clear error.
  Plain `http://` clone/fetch/push work.
- No merge/rebase/stash/tags creation, no short-oid or
  `HEAD~1` revision syntax, first-parent `log` only.
- `.gitignore`: root file only, no negation, no `**`.
- New files are always mode 100644 (Ferra has no stat builtin;
  an existing index mode is preserved, checkout honours 100755).
- No `.git` file (worktree/submodule) support, no packed-refs
  writing (reading works), no thin packs, no shallow clones.
- Identity comes from `.git/config` user.name/user.email, with
  a built-in default; commit timestamps are UTC (+0000).

## License

See `LICENSE` — placeholder pending the project owner's choice.
