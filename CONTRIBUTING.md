# Adding a tool

One file in `tools/` tells what is known about a tool. Run `tools/embed.sh` after a change, then `blood test`: the
examples in the file are its test.

| Part | Meaning |
|---|---|
| `programs` | names of the program, as its file is called |
| `heavy` | words that make a command heavy. `*` is every command, `assemble*` every word that begins so. `test` also fits `test:unit` and `unit-test` |
| `light` | words that make it a server, a watcher or a quick question. They win |
| `packages` | first words after which come names of packages: `pnpm add vitest` tests nothing |
| `installs` | first words that change what is installed. Two of them in one checkout wait for each other |
| `suite` | commands that run every test: one of `words`, all of `with`, nothing that begins with one of `without` |
| `start` | how to tell the tool its number of workers: `flags` after a word or the program, or `env`. `unless` lists the flags that mean a person chose already |
| `links` | which of the programs to catch when typed, if not all |
| `in_front` | programs that an activated Python environment puts before the links |
| `examples` | `heavy` and `light` are required, `suite` and `part` if there is a `suite` |

Only the first three words after the program are looked at, and paths and flags are skipped.

A tool that starts its workers as processes or threads can often be resized while it runs. That takes a few lines in
`cli/worker_gate.blood`, or a wrapper as for Cargo. Wait for the slot where no timeout of the tool is counting, give it
back when the worker runs out of work, and show in the pull request what happens when the limit goes 6 → 2 → 6 in the
middle of a real suite.

# Everything else

Open an issue first for more than a fix. Write the test before the code, keep comments to what the code cannot say, and
run what the README lists under "Work on it".
