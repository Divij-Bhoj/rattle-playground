# Starter programs

Three small verified programs, from easy to less easy. Each is a Rattle crate
with the same layout:

| Path | What's in it |
|---|---|
| `src/lib.rt` | The code, and its contracts (`requires`, `ensures`) |
| `specs/Lib.antt` | The math that the contracts talk about, in AnTT |
| `proofs/` | The proofs, also in AnTT |
| `BUILD.bazel` | The Bazel rule. Building the crate proves it. |

Run them all with `make verify` from the repository root. It proves the three
crates and then runs `demo/`, which prints what each function returns.

> [!NOTE]
> All three proofs check, and the demo prints `demo/expected.txt`, with the
> pinned compiler, on a desktop and in a free codespace. The first
> `make verify` takes about 25 minutes there, since it also checks Rattle's
> logic and standard library.

## 1. `max_of_two`: your first contract

`max(x, y)` returns the larger number. Its contract says
`result ≡ specs.larger x y`, and the proof splits on which way the `if` went.
Adapted from Rattle's own `tests/programs/separate/a`.

Try this: change the body to `if x < y { x } else { y }` and run `make verify`.
The build fails and prints the goal it can't prove.

## 2. `safe_get`: no out-of-bounds reads

Rattle has no run-time bounds checks. Every `values[index]` is a goal that
must be proved before the program builds. The file shows the two ways:

- `get_in_bounds` has a `requires`, so its callers must prove the index is
  in bounds. It compiles to a plain load.
- `safe_get` checks with an `if`, which gives the compiler the fact it needs,
  and returns `None` otherwise.

There are no handwritten proofs: a default tactic proves every goal.

Try this: delete the `if` in `safe_get` and call `get_in_bounds` directly.

## 3. `binary_search`: loops need an invariant

A tactic can't guess what stays true in a loop, so
`proofs/Invariants.antt` says it: the window `low..high` stays inside the
slice. It also gives a *measure*, `high - low`, which shrinks every turn, so
the loop must end (that is what `#[total]` needs).

What is proved: no out-of-bounds read, no overflow, it terminates, and a
`Some(i)` is always right. What is not: that it finds the target whenever
it's there.

Exercise: define `IsSorted` in `specs/Lib.antt`, add
`requires { specs.IsSorted values.now }`, and strengthen the
`ensures` so that `None` means "not in the list". You will need a stronger
invariant: everything before `low` is smaller than `target`, and everything
from `high` on is larger.

## When a proof fails

The build prints each open goal with the facts known at that point. Rattle's
guide explains how to answer one by hand. You can also write `?` in a proof
to see what is needed there. Useful reading in `rattle-src/rattle/`:

- `docs/GUIDE.md`: the language and contracts
- `docs/REFERENCE.md`: the details, including the full loop example
- `../skills/`: two skills for AI assistants that write Rattle and AnTT
