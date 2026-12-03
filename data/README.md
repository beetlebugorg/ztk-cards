# data

The sample data of the app: the word lists that make the invented names, and the sample sets and cards. `core/sample.tcl` builds the sample collection from these files.

## Files

| File | Item | What it holds |
|---|---|---|
| `words.tcl` | 10 | The invented first names, last names, towns, and mascots. |
| `sample.json` | 10 | The sample sets and cards, with names from `words.tcl` only. |

## Rules

- No real player, team, league, league mark, logo, card maker brand, or card picture. Section 2 of the spec is the rule.
- Each sample name comes only from `words.tcl`. A person checks the word lists one time by hand, and a test checks each sample name against them.
- The card art is drawn from the seed of a card. No image file of a card is in the repository.
- The photos of a user stay in the data folder of the app, outside the repository.
- No grading company has a name. The grade is a generic scale, and `gradedBy` is free text.