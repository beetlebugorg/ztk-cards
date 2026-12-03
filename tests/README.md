# tests

The tests of the app. The layout follows the layers, and each kind of test has its runner.

## Folders

| Path | Item | Runner | What it holds |
|---|---|---|---|
| `core/*.test` | 3 to 11, 43 | `ztcl test` | The model, the rules, the store, import and export, and the price sheet. |
| `model/*.test` | 14 to 18 | `ztcl test` | The view models. |
| `cli/*.test` | 12 | `ztcl test` | The commands and the help texts. |
| `tk/*.tcl` | 19 to 31, 40, 42, 44 | `ztk --headless` | The Tk UIs of both layouts. |
| `native/*.tcl` | 33 to 38 | Simulator or emulator | The native UIs. |
| `data/` | 9 | the tests that need it | The CSV, JSON, and price files of the tests. |

`tools/test.sh` runs each test that the host can run, and `tools/help.sh` checks the help texts. Item 12 adds them, and item 44 adds the Tk runner `tests/tk/run.tcl`.

## Rules

- Each name in a test is made up. No real player, team, league, or card maker brand.
- A function that must be stable gets a test that runs it twice. An id function gets a test with one fixed value.
- A text input gets a test with text outside ASCII.
- The name of a proc says what the proc returns. A test that is true for bad input has a name such as `HasControl`.
- A core test uses no Tk, no clock, and no random. A caller gives the time and the seed. A core test reads no file, except the test data of `tests/data/`; the store tests use a temporary folder with `--allow file,channels`.
- A test file leaves no output in git. Screenshots and build output go to `build/` or `_site/`.