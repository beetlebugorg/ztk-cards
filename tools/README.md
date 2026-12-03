# tools

The scripts of the build, the tests, the docs, and the release. A script runs from the root of the repository and writes its output to `build/` or `_site/`, which git ignores.

## Files

| File | Item | What it does |
|---|---|---|
| `test.sh` | 12 | Runs each test that the host can run. |
| `help.sh` | 12 | Checks `--help` of the built program. |
| `native-test.sh` | 38 | Runs the native tests on a Simulator or an emulator. |
| `shots.tcl` | 45 | Makes the screenshots of the docs. |
| `icon.tcl` | 46 | Makes the PNG icon from `brand/mark.svg` at build time. |
| `bundle.sh` | 47 | Makes the bundle of each target. |
| `apimap.tcl` | 50 | Makes the API map page at the docs build, and checks the areas. |
| `api-areas.txt` | 50 | Lists the API areas that must have a file. |

## Rules

- A script names the runner with `ZTCL` or `ZTK` when the host has it, and uses `ztcl` or `ztk` from the PATH otherwise.
- No script writes into git. The icons, the screenshots, the API map page, and the bundles are build output.
- A script that needs a Mac, Windows, or an emulator says so and stops with a clear message on another host.
- A shell script starts with `#!/bin/sh` and `set -eu`. A Tcl script starts with the header of section 6.2 when it shows an API.