# Build provenance of the prebuilt binary

The prebuilt compiler is optional, unofficial and
[not part of the trust chain](README.md#trust-model). This page records how it
was built, so that you can check it. Don't take this page's word for it:
[rebuild it](#check-it-yourself).

One binary is published.

## `rattle`, release `compiler-3237c14`

| | |
|---|---|
| sha256 | `f33002fbf311d44a0c1d4df229dbcbed5bdb06e401a992fb12f615fdc35747e0` |
| Size | 111,869,920 bytes |
| Source | [anthropics/rattle](https://github.com/anthropics/rattle), unmodified |
| Rattle commit | [`3237c1496bb7566637d2bacf51c67d8c984d4e56`](https://github.com/anthropics/rattle/commit/3237c1496bb7566637d2bacf51c67d8c984d4e56) |

### Where the published file came from

I built it in a GitHub Codespace on 20 and 21 December 2026 and uploaded it from
there. I didn't record that codespace's exact tool versions, and it is deleted,
so **that build is not documented well enough to rely on**.

What ties the file to the source is that clean builds in public CI, listed below,
gave the same sha256. Their logs show the source, the tools and the result.

### Builds

| Build | Where | Folder | Result |
|---|---|---|---|
| 1 | [CI run 51746449123](https://github.com/Divij-Bhoj/rattle-playground/actions/runs/51746449123), build a | `.playground/build-a` | same sha256, after 4 h 24 min |
| 2 | The same run, build b, on another runner | `.playground/build-b` | same sha256, after 5 h 38 min plus a stage that it had to repeat when it moved to a second runner |
| 3 | [CI run 51644639636](https://github.com/Divij-Bhoj/rattle-playground/actions/runs/51644639636), build a | `.playground/build-a` | same sha256 |
| 4 | [CI run 50903629521](https://github.com/Divij-Bhoj/rattle-playground/actions/runs/50903629521), job build-1 | `rattle-src` | same sha256 |
| 5 | The same run, jobs build-2 and build-3, which started again from nothing | `rattle-src` | same sha256 |
| 6 | The owner's desktop PC, 20 December 2026. No public log. | outside the checkout | same sha256 |

Run 51644639636 also started a build b, which failed before it had a compiler to
compare. It had moved to a second runner, where Cargo's downloads were missing.
That was a bug in this repository's scripts, fixed before run 51746449123.

GitHub deletes CI logs after a while, so the logs of builds 1 and 2 are also in
the release, as `build-logs.tar.gz`.

### Tool versions of builds 1 and 2

```text
rattle repository      https://github.com/anthropics/rattle.git
rattle commit          3237c1496bb7566637d2bacf51c67d8c984d4e56
playground commit      fad3455461ace42fdd5b52ba86952b068022762f
os                     Ubuntu 24.04.5 LTS
kernel                 7.0.0-1020-azure
cores                  4
memory                 15.6 GiB
runner image           ubuntu24 20261129.29.1
rustup                 rustup 1.29.3 (edbc831ce 2026-11-02)
rust toolchain         nightly-2026-08-15
rustc                  rustc 1.99.0-nightly (d453bdd8f 2026-08-14)
rustc llvm             23.1.0
cargo                  cargo 1.99.0-nightly (eb98b54bc 2026-08-11)
bazelisk               v1.31.0 (sha256 37c6c243a5a0d2cb6a16a74012c108c47ae9eb5c0455251881e66e7f393a4ce1)
bazel                  bazel 9.3.1
gcc                    gcc (Ubuntu 13.3.0-6ubuntu2~24.04.1) 13.3.0
ld                     GNU ld (GNU Binutils for Ubuntu) 2.42
bash                   5.2.21(1)-release
coreutils              sha256sum (GNU coreutils) 9.4
```

Which of these can change the binary:

- **rustc** builds AnTT, which is linked into the compiler. Rattle pins it, and
  Cargo's lock file pins the crates.
- **gcc and ld** are recorded because Rattle asks for gcc, but its bootstrap
  links with the Rust toolchain's own linker and musl library
  (`rattle/bootstrap/for-musl.sh`). Build 6 ran on a machine with GCC 16.2.1,
  and gave the same bytes.
- **Bazel** isn't used by the bootstrap. `make verify` uses it to check proofs.

### Build commands

Builds 1 and 2 each ran this, with their own `PG_VERIFY_DIR`:

```bash
git clone https://github.com/Divij-Bhoj/rattle-playground.git
cd rattle-playground
git checkout fad3455461ace42fdd5b52ba86952b068022762f
bash scripts/verify-binary.sh --build-only
```

That script does the following:

1. `scripts/setup.sh` clones Rattle at the commit above, and
   `scripts/check-source.sh` checks it.
2. `(cd antt && rustup toolchain install && rustup target add x86_64-unknown-linux-musl)`
   installs the pinned Rust.
3. `scripts/build.sh` runs the stages of Rattle's `rattle/bootstrap.sh`, with the
   functions in Rattle's own `bootstrap/steps.sh`: `build_antt`,
   `generate_sources`, `bootstrap/mounts/generate.sh`, `compile_with_antt`,
   `compile_with_prover`, `build_image`, `link`, and three rounds of `optimize`
   and `link`. Below 30 GiB of memory, as on these runners, it replaces one
   function, `compile`, with a version that starts fewer processes at once.
4. The last two compilers, stages 4 and 5, have to be the same, byte for byte.

## Check it yourself

```bash
bash scripts/verify-binary.sh
```

It builds from a fresh clone, downloads the published binary, compares the two
and prints `MATCH` or `MISMATCH`.

GitHub also holds a signed record that CI run 51746449123 produced this file:

```bash
gh release download compiler-3237c14 -R Divij-Bhoj/rattle-playground -p rattle
gh attestation verify rattle -R Divij-Bhoj/rattle-playground
```

That shows which workflow in this repository made the file. It doesn't show that
the workflow is honest, so read it, or rebuild.

## What this doesn't show

- **Nobody independent has reproduced it yet.** I started every build above. If
  you reproduce it, or can't, please
  [open an issue](https://github.com/Divij-Bhoj/rattle-playground/issues/new/choose).
- **Every build used the same Rust toolchain**, downloaded from the Rust project.
  If that were compromised, every build would give the same bad compiler.
- **Every build used `scripts/build.sh` in low-memory mode.** I haven't compared
  it with a run of Rattle's own `bootstrap.sh`, which needs 32 GB of memory.
- **The same bytes don't mean a correct compiler.** They mean that the binary is
  what this source builds.
