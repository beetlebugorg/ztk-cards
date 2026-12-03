# cli

The command line program. It uses `core/` and has no Tk. `main.tcl` starts it when Tk is absent.

## Files

| File | Item | What it holds |
|---|---|---|
| `cli.tcl` | 12 | The commands, the help texts, and `cardbox::cli::main`. |

## Rules

- A command calls `core/`. It holds no rule of the model, the grades, the filter, or the store.
- Each command has help text, and `tools/help.sh` checks it.
- A caller gives the time and the seed. The CLI reads the clock; `core/` does not.
- The tests are in `tests/cli/` and use a memory store.
- A test uses made-up names, also outside ASCII.