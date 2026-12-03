# assets

The style of the app. `ui/tk/parts/theme.tcl` reads the stylesheet for the Tk widgets, and the same file gives the colors of the native screens.

## Files

| File | Item | What it holds |
|---|---|---|
| `app.css` | 20 | The stylesheet: the colors of dark and light, the fonts, the spacing, and the touch sizes. |

## Rules

- The stylesheet is source text. No image, no icon, and no font file goes here.
- The colors have a dark and a light value, and a text color keeps the contrast of WCAG 2.2 AA on its background.
- A touch target is at least 44 logical pixels on a phone layout.
- A generated file, such as a PNG icon or a screenshot, stays out of git.