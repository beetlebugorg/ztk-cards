# Changelog

## Unreleased

### Changed

- Issues with forms in place of Discussions: ISSUES.md, and the forms Bug, Idea, and Question in `.github/ISSUE_TEMPLATE/`.

- **The filter (issue #6):** the query language of the CLI, with words, `key:value`, comparisons, `want`, and `photo`, and a stable sort by number, year, grade, or value.
- **The value (issue #5):** the value of a card from a base value and the factor of its grade, a value by hand that wins, and the totals of a collection and of each set. Each value has two decimals.
- **The grade (issue #4):** the scale of 19 grades and their labels, one canonical form of a grade ("9", not "9.0"), the suggested grade from the sub-grades, and the centering grade.
- **The repo front (issue #1):** the README with the API map as its first link, AGENTS.md, WRITING.md, PROCESS.md, CONTRIBUTING.md, ISSUES.md, SECURITY.md, CHANGELOG.md, the issue forms, `.github/ISSUE_TEMPLATE/config.yml`, `.gitignore`, and a README in each folder of the tree.
- **The project and the start (issue #2):** `ztcl.project` as one app with the allow list of the CLI and the GUI until ztcl#1373 closes, `main.tcl` that starts the GUI when Tk is present and the CLI otherwise, the stub of `ui/app.tcl` that item 19 replaces, and the source mark `brand/mark.svg`.
- **The card model (issue #3):** the card record, normalize, validation, deterministic ids from a time and a seed, and photo names. `ztcl test` runs 89 tests of the model.