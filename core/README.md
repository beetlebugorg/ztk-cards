# core

The model, the rules, the store, and import and export. This folder has no UI. The CLI and each view model use it, so one rule has one implementation.

## Files

| File | Item | What it holds |
|---|---|---|
| `model.tcl` | 3 | The card record, normalize, validation, ids, and photo names. |
| `grade.tcl` | 4 | The scale, the labels, the sub-grade rule, and centering. |
| `value.tcl` | 5 | Value by grade and totals. |
| `filter.tcl` | 6 | The query language, filter, and sort. |
| `sets.tcl` | 7 | Sets, completion counts, and the want list. |
| `store.tcl` | 8 | The JSON store, safe write, schema version, and the memory store. |
| `paths.tcl` | 8 | The data folder rule. |
| `csvio.tcl` | 9 | CSV in and out. |
| `jsonio.tcl` | 9 | JSON in and out. |
| `sample.tcl` | 10 | The sample collection from `data/`. |
| `checklist.tcl` | 11 | The PDF checklist. |
| `prices.tcl` | 43 | The price sheet. It is off until the user types a URL. |

Today the folder has `model.tcl`, `grade.tcl`, `value.tcl`, `filter.tcl`, `sets.tcl`, `csvio.tcl`, `jsonio.tcl`, `sample.tcl`, and `checklist.tcl`. Each other file comes with its item.

## Rules

- The model and the rules call no Tk, no clock, no file, and no random. A caller gives the time and the seed of an id.
- `store.tcl`, `paths.tcl`, and `prices.tcl` are the host edge. A caller gives them the folder, the channel, or the URL.
- `csvio.tcl` and `jsonio.tcl` convert text, and `checklist.tcl` makes the bytes of a PDF. A caller gives them the text or the bytes of a font, and reads and writes the channel.
- Each file that shows an API starts with the header `What this shows`, `APIs`, `Platforms`, and the SPDX line for MIT.
- A test of each file is in `tests/core/` and runs with `ztcl test`.
- A test uses made-up names. A text input gets a test with text outside ASCII. An id gets one fixed value and a test that runs it twice.