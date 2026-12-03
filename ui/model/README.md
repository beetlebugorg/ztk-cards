# ui/model

The view models. Each one gives the data and the behavior of a screen with no Tk and no native call. A renderer draws the result, and the tests run with `ztcl test` and no capability.

## Files

| File | Item | What it holds |
|---|---|---|
| `session.tcl` | 14 | The session and the navigation intents: open a card, back, show a set. |
| `collection.tcl` | 15 | The rows of the collection, the sections, search, and the actions. |
| `card.tcl` | 16 | The detail of one card. |
| `form.tcl` | 17 | The form spec: the fields, the kinds, the choices, the checks, and save. |
| `sets.tcl` | 18 | The sets screen. |
| `settings.tcl` | 18 | The settings screen. |

## Rules

- No Tk, no native call, no clock, no file, and no random. A caller gives the time and the seed.
- A view model calls `core/`. It does not call a renderer and it does not call another renderer.
- The state that a switch must keep is in `session.tcl`.
- The tests are in `tests/model/` and run with `ztcl test`.
- A test uses made-up names, also outside ASCII.