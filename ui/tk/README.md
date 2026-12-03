# ui/tk

The Tk renderer. It draws the view models with Tk widgets in two layouts: the desktop layout and the Tk mobile layout. The web on a phone and a narrow desktop window use Tk mobile.

## Folders

| Folder | Item | What it holds |
|---|---|---|
| `parts/` | 20 to 25, 42 | The parts of both layouts: the drawn card, shine, motion, centering, the form, the filter bar, the theme, msgcat, and the limits. |
| `desktop/` | 26 to 28 | The panes and the grid, the menus and the keys, and drops of files. |
| `mobile/` | 29, 30 | The tab bar, the navigation stack, the rows, the detail, the insets, and the soft keyboard. |

The files are `parts/cardview.tcl`, `parts/shine.tcl`, `parts/motion.tcl`, `parts/centering.tcl`, `parts/form.tcl`, `parts/filterbar.tcl`, `parts/theme.tcl`, `parts/i18n.tcl`, `parts/limits.tcl`, `desktop/window.tcl`, `desktop/menus.tcl`, `desktop/drop.tcl`, `mobile/shell.tcl`, `mobile/list.tcl`, `mobile/detail.tcl`, and `mobile/insets.tcl`.

## Rules

- A renderer calls `ui/model/` and `ui/services/`. It does not call the native renderer.
- A renderer keeps no state that a switch can lose. The session is in `ui/model/session.tcl`.
- The card view and the centering tool are Tk only. The native renderer shows them in its Tk card screen.
- The Tk tests are in `tests/tk/` and run headless with `ztk --headless`. Item 44 adds `tests/tk/run.tcl` and `tools/test.sh`.
- The colors come from `assets/app.css` and the texts from `msgs/` through `parts/i18n.tcl`.