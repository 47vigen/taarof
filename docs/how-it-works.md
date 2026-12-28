# How it works

## A run

`taarof go test ./...`, or `go test ./...` that a link caught, is a **run**. It waits until its memory fits, starts the
command, and stays as its parent until it ends. The exit status, signals and output are those of the command.

What it needs is what it took the last times in this project. A tool with workers may begin with two of them and grow. It
waits a minute at most, or ten while the Mac is tight, and then starts anyway: late is better than never.

## Slots

A worker, which is a test process, a thread or a compiler, takes a **slot** before it begins a file, a test or a crate.
A slot is a file in the run's folder that the worker keeps locked. The kernel frees it however the worker ends, so
nothing has to be cleaned up after a crash. The run's `limit` file says how many slots there are. Workers read it again
each time they wait, and that is how a run grows and shrinks.

Every tool needs its own small piece to do that:

| Tool | How its workers are reached |
|---|---|
| Go | `GOFLAGS=-exec`, so each test program starts through this one |
| vitest, Jest, Playwright, `node --test` | a file that Node loads first (`NODE_OPTIONS=--require`) |
| `bun test --parallel` | the same file (`BUN_OPTIONS=--preload`) |
| pytest with xdist | a plugin that pytest finds through `PYTHONPATH` |
| Cargo | `RUSTC_WRAPPER`; your own wrapper, such as sccache, stays, and then the build is not resized |

They wait where no timeout is counting. `go test` is the exception: it counts the wait, so a Go test waits 50 s at most
and then runs. All others wait five minutes at most. If the limit file is gone, workers simply run.

## Limits

Once a second one of the running `taarof` processes looks at the Mac and moves the limits. There is no daemon. If that
process ends, another takes over.

- **Tight** is less than 8% of memory free, or memory moving to disk. The widest run gives up a third of its workers,
  down to one, and the next cut waits until this one has landed.
- **Room** is more than 12% free after one more worker, and a core for it. The run with the fewest workers that wants
  more gets them, up to twice what it has.
- After swapping nobody grows for ten seconds: the room that swapping makes is not real.
- With no free cores a wide run hands a worker to a narrow one.

## Being caught

`taarof init` makes links such as `go` and `pnpm` that lead to this program, and puts their folder first in the PATH of
an agent's shells. Called as `go`, it looks at the words, starts a run for `go test`, and becomes the real `go` for
everything else. The command itself is never rewritten, so your rules about allowed commands still fit it.

Turborepo passes only the variables it knows on to its tasks. There, a worker finds its run among its parents.

## Failures

- A run that failed after a timeout, or was killed, while others held the cores or memory was tight, says so.
- Without a terminal the output also goes to a file for a day, and a failed run names it, so nobody runs a test twice to
  read it.
- When the state folder cannot be used, a command runs as if this tool were not there, and says so.

## What it keeps

| Where | What |
|---|---|
| `/tmp/taarof-<uid>` | the runs of now. Sandboxed agents may write there; other users may not |
| `~/Library/Application Support/taarof/log` | one line for each run, with its command line, for 30 days |
| `~/.local/share/taarof` | the links, and the files that Node and pytest load |
| `~/Applications/taarof.app` | opens the panel again after Quit; a link to this program |
| `~/.config/taarof` | your settings |
| `~/Library/Application Support/taarof/panel.json` | which cards are on the desktop, and where |

Nothing is sent anywhere, except that the panel asks your other Macs over your own ssh.
