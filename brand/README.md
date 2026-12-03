# brand

The source mark of Cardbox. The mark is a card drawn as SVG, with no text and no real logo. `brand/mark.svg` is source text and stays in git.

## Files

| File | Item | What it holds |
|---|---|---|
| `mark.svg` | 2 | The mark: a cream card, a red field, a circle, and two lines. |

## Rules

- No binary file goes in this folder. Item 46 adds `tools/icon.tcl`, which makes the PNG icon at build time from `mark.svg`.
- A change of the mark stays a change of the SVG source. The build makes each size.
- The mark uses no real team, league, or card maker mark.