# ui

The graphical app. One view model has two renderers: Tk and native. This folder holds the start of the GUI, the switch rule, the view models, the two renderers, and the platform services.

## Files and folders

| Path | Item | What it holds |
|---|---|---|
| `app.tcl` | 2, 19 | The start of the GUI. It is a stub of item 2, and item 19 replaces it. |
| `switch.tcl` | 19 | The switch rule and the debounce of a resize. |
| `model/` | 14 to 18 | The view models: pure Tcl, no Tk, and no native call. |
| `tk/` | 20 to 31 | The Tk renderer: the desktop and the Tk mobile layouts. |
| `native/` | 32 to 37 | The native renderer for iOS and Android. |
| `services/` | 23, 39, 41 | Photos, tilt, feedback, and links. |

## The seam and the layers

A view model gives the data and the behavior of a screen: the sections, the rows, the actions, the fields of a form, and the intents of navigation. A renderer is thin and draws that view model. The rules of section 6.2 are:

1. `ui/model/` calls no Tk command, calls no native API, and reads no clock. A caller gives the time and the seed.
2. A renderer calls `ui/model/` and `ui/services/`. It does not call another renderer. The one exception is that the native renderer shows the Tk card view of `ui/tk/parts/`.
3. A renderer keeps no state that a switch can lose. The state is in `ui/model/session.tcl`.
4. Each file that shows an API starts with the header of section 6.2.

## The switch

iOS and Android use the native UI. Each other platform uses the Tk mobile layout when the window is less than 600 logical pixels wide, and the desktop layout otherwise. The preview `--ui mobile` forces the Tk mobile layout. Item 19 adds the rule, and item 31 keeps the session through a live switch.