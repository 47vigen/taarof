# taarof

<a href="docs/film/taarof.mp4?raw=true">
  <picture>
    <source media="(prefers-reduced-motion: reduce)" srcset="docs/film/poster.jpg">
    <img src="docs/film/loop.webp" width="800" alt="Four cartoon agents beat up the words TEST and BUILD until the memory of their one Mac is full. Then two of them stop at a door: after you. No, after you. Taarof.">
  </picture>
</a>

**Taarof** is the Persian art of saying "no, you go first". This tool teaches it to the heavy commands of your Mac.

When several coding agents work on one Mac, each starts its tests as if it were alone. Together they want more than there
is, the Mac starts swapping, and tests fail with timeouts that have nothing to do with the code. `taarof` stands
in front of those commands, lets each begin when there is room, and then changes how many workers each one has **while it
runs**: more when another run ends, fewer when memory gets tight.

- Agents and scripts change nothing. They type `go test`, `pnpm test` or `pytest`, and it is caught.
- Both memory and CPU are watched. No daemon, no queue server, no telemetry, nothing leaves your Mac.
- A panel in the menu bar shows who has the memory, CPU and storage, and can stop a run. It can show your other Macs too,
  and put a small card for each on the desktop.
- When a run fails because the Mac was crowded, it says so, so that nobody goes looking for a bug.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/panel-dark.png">
  <img src="docs/panel-light.png" width="680" alt="The panel: a ring of the memory with a color for each project, CPU, storage, the last ten minutes, and the runs with their workers. Beside it the small card for the desktop.">
</picture>

It needs a Mac with Apple silicon and macOS 15 or newer, and is written in [Blood](https://blood-lang.org). This is the
first release, and so far only two Macs use it. Please open an issue when it does something odd on yours.

## Install

```
brew install 47vigen/tap/taarof
taarof init
```

`taarof init` finds Claude Code and OpenCode, shows what it will change, and asks. Other agents are caught when you also
say yes to the terminal. We saw that work with Antigravity; Codex, Cursor and Gemini should, but nobody has tried them yet. `taarof init --dry-run` only looks,
`--show` tells what is on, and `--remove` takes everything out again. Then `brew uninstall taarof`.

To run one command as if this tool were not there: `TAAROF_OFF=1 go test ./...`.

## What it does with a command

| | Command | While it runs |
|---|---|---|
| **Resized** | `go test`, vitest, Jest, Playwright, `node --test`, `bun test --parallel`, `pytest -n` (xdist), `cargo build`, `test`, `check` and `clippy` | gets and gives back workers |
| **Sized once** | `xcodebuild`, `swift build` and `test`, Gradle, Turborepo, Nx | starts with as many workers as fit |
| **Waits** | other builds, linters, type checks, Maven, tox; anything you start as `taarof COMMAND` | waits for memory, then keeps what it takes |
| **Left alone** | `dev`, `watch`, `start`, `install`, `--version` and everything not known | nothing, and it costs under 2 ms |

It does not matter how deep they are: a `task check` or `make test` that starts Go and Playwright is one run, and both
are resized.

Browser tests of one checkout wait for each other, because they fight over ports, and so do two installs.

Some cases are measured but not resized: `bun test --parallel --no-isolate` after its first files, `node --test` with
`--test-timeout`, Cargo with a compiler wrapper of your own such as sccache, and Jest when it runs everything in one
process because the tests are short.

**What it cannot do.** macOS has no way to take memory from a running process. Only programs with several workers can
shrink, and only when a worker ends a file or a test. A program that is one process keeps what it took.

## Commands

```
taarof COMMAND [ARGS...]   run any command this way, known or not
taarof status              what is running, as JSON
taarof kill ID             stop a run and everything it started
taarof report [DAYS]       runs, waiting, crowded failures, and commands that went around it
taarof mcp                 status, report and kill for agents, as an MCP server
```

## Settings

`~/.config/taarof/config.json`, all of it optional:

```json
{
  "full_checks": 2,
  "leave_alone": ["pnpm lint"],
  "macs": ["studio"]
}
```

- `full_checks`: how many whole suites, such as `go test ./...` or `task check`, may run at once. Without it, as many as
  fit in memory. Set it when your suites share one database: its load is not seen here. In our case five suites at once
  took four times as long as one, and three of them failed on a database that answered too late; two took no longer.
- `leave_alone`: beginnings of commands that are not to be caught.
- `macs`: names `ssh` knows. The panel shows those Macs, which need `taarof` too.

**Another tool?** Describe it in `~/.config/taarof/tools/NAME.json`. Maven, for example:

```json
{
  "name": "Maven",
  "programs": ["mvn", "mvnw"],
  "heavy": ["test", "verify", "package", "install", "compile"],
  "light": ["--version", "--help"],
  "examples": { "heavy": ["mvn test"], "light": ["mvn dependency:tree"] }
}
```

`tools/` has all of them, and [CONTRIBUTING.md](CONTRIBUTING.md) explains every part. A file like this is never read from
a repository, because it decides what runs on your Mac.

## Does it cost anything?

Measured on an 11-core Mac with 18 GB:

| | plain | with taarof |
|---|---|---|
| a command that is left alone | 1.7 ms | 3.5 ms |
| four vitest suites at once, enough memory for all, five rounds | 19.8 to 25.0 s, median 22.9 | 22.4 to 28.0 s, median 24.1 |

So where there is room for everything it costs a little, about 5% here, because runs that start together begin narrow. It
is there for the moment when there is no room. We have no clean measurement of that moment yet, only what it was like
without it: see `full_checks` above.

The panel in the menu bar takes 0.04% of a core and 11 MB while it is closed, about 3.5% while it is open, and about 0.25%
and 85 MB with a card on the desktop.

## How it works

[docs/how-it-works.md](docs/how-it-works.md) has the whole story: slots, limits, and what happens when something breaks.
[docs/state.md](docs/state.md) describes the files that other programs may read.

## Work on it

```
blood pkg fetch
tools/embed.sh && blood test
blood check cli machine panel
blood build taarof.main -o build/taarof && tests/safety.sh && tests/init.sh
blood build panel.main -o build/panel
```

`./install.sh` puts your build in `~/.local/bin`. A bare `blood check` also checks Blood's own `objc` package, which
0.0.25 refuses in seven functions that are not used here.

[Apache 2.0](LICENSE). The binaries contain parts of Blood; see [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).

The film at the top was made with [Bloodshot](https://github.com/anomalyco/bloodshot).
[Download it whole](docs/film/taarof.mp4?raw=true): 59 seconds, with sound, 7 MB.
