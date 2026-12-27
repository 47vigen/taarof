# The state file

`$TAAROF_HOME/state.json` (default `/tmp/taarof-<uid>/state.json`, because agents run commands in sandboxes that may write to `/tmp` but not to the home folder) is the only thing the panel reads about runs.
The controlling run replaces it whole, about once a second, while anything runs. When the last run ends it writes one
final state with no runs and stops. So a file whose `at_ms` is older than 5 s means nothing is running.

```json
{
  "at_ms": 1798300000000,
  "runs": [
    {
      "id": "51234",
      "project": "shop/api",
      "command": "go test ./...",
      "state": "running",
      "elastic": true,
      "live": 6,
      "limit": 6,
      "trend": 1,
      "mb": 1900,
      "started_ms": 1798299960000,
      "note": ""
    }
  ],
  "outside": [{ "pid": 5120, "project": "web", "command": "next build", "mb": 2400 }],
  "today": { "runs": 12, "failures": 3, "crowded_failures": 1, "waited_s": 40, "stopped": 0, "outside": 2 }
}
```

- `state` is `running`, `waiting` or `stopping`. A waiting run has not started; `note` says why in a few plain words:
  memory, another run that uses the same checkout, or two full checks that are already running.
- `elastic` runs have workers: `live` of them hold a slot, `limit` is how many may. `trend` is -1, 0 or 1: which way the
  limit last moved. A run that is not elastic has `live`, `limit` and `trend` at 0.
- `mb` is the memory of the whole process tree.
- `outside` lists heavy commands that run without this tool.
- `crowded_failures` are runs that hit a timeout, or were killed, while the machine was short of CPU or memory.
- `today.stopped` are runs a person stopped, and they are not failures. `today.outside` counts the different heavy
  commands seen without this tool.

Machine-wide memory and CPU are not in the file: read them with the `machine` package.

## Stopping a run

`taarof kill ID` stops the run with that `id`: it leaves a `stop` file in the run's folder, and the run itself ends its
whole process tree, politely first and by force after five seconds. Nobody signals a pid from the state file, because by
then it may belong to something else. It exits 0 once the run is gone and 1 when there is no such run.

## Watching another Mac

`taarof watch` prints one JSON line a second until its output closes:

```json
{ "mac": { "total_mb": 16384, "used_mb": 9100, "cpu_pct": 41, "cores": 12, "disk_mb": 471482, "disk_free_mb": 19870 }, "state": { "at_ms": 0, "runs": [] } }
```

`state` is the file above, already emptied when it is stale. An older `taarof` leaves out `disk_mb` and `disk_free_mb`.
The panel runs it over `ssh` for every name in `macs` in `~/.config/taarof/config.json`, but only while it is open or the
card of that Mac is on the desktop.

For tests, `TAAROF_HOME` names another state folder, whose settings are in `settings/config.json`, and `TAAROF_BIN`
another folder with `taarof` in it.

## The panel's own file

`~/Library/Application Support/taarof/panel.json`, or `$TAAROF_HOME/panel.json`, says which cards are on the desktop and
where. Only the panel reads and writes it:

```json
{ "cards": [{ "mac": "", "on": true, "at": { "x": 1200, "y": 40 } }, { "mac": "studio", "on": false, "at": null }] }
```

`mac` is empty for this Mac. `at` is the bottom left corner in points, from the bottom left of the screen with the menu
bar. When no screen holds that place the card lies in the top left corner of the first one, and goes back when it can.
