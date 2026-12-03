# ui/native

The native renderer for iOS and Android. It draws the same view models as `ui/tk/` with the native views of ztk: tab screens, navigation stacks, list screens, form screens, alerts, and pickers. Item 32 writes the adapter and expands this page.

## Files

| File | Item | What it holds |
|---|---|---|
| `views.tcl` | 32 | The iOS or Android namespace and the feature checks. |
| `shell.tcl` | 33 | The tab screen and the navigation stacks. |
| `collection.tcl` | 34 | The `ListScreen` of the collection, search, and the swipe actions. |
| `card.tcl` | 35 | The card screen: a `TkScreen` on iOS, the Tk window on Android. |
| `form.tcl` | 36 | The native form from the form spec of `ui/model/form.tcl`. |
| `sets.tcl` | 37 | The sets and settings screens. |

## Rules

- A renderer calls `ui/model/` and `ui/services/`. It does not call the Tk renderer, except for the Tk card view that `card.tcl` shows.
- A renderer keeps no state that a switch can lose. The session is in `ui/model/session.tcl`.
- `views.tcl` checks each feature before it uses it. A missing feature gives a clear fallback or a clear error.
- iOS shows the card in a `TkScreen`. Android shows it in the Tk window until ztk#910 gives it a `TkScreen`.
- The native tests are in `tests/native/` and run on a Simulator or an emulator. A headless fake of the native views is ztk#918.
- A check that needs a Mac or an Android emulator is a hand check at a release, as section 13 D6 says.