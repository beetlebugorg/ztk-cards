# msgs

The texts of the app, one file for each language, for `msgcat` through `ui/tk/parts/i18n.tcl`. English is the first language and Spanish is the second, as section 13 D8 says.

## Files

| File | Item | What it holds |
|---|---|---|
| `en.msg` | 20 | The English texts. |
| `es.msg` | 20 | The Spanish texts. |

## Rules

- Each text that a user sees comes from a catalog. No renderer holds a literal label.
- The two catalogs have the same keys. A missing key is a test failure.
- The names of players, teams, and sets stay out of the catalogs. The data gives them.
- Use invented names in examples and tests, also outside ASCII.