# Agent instructions

Cardbox is the sample app of ztk: one Tcl code base gives a desktop UI, a Tk mobile UI, a native phone UI, and a command line program. The program is `cardbox`. The approved design is [docs/dev/spec.md](docs/dev/spec.md). Read the section of your item before you change code.

Read [WRITING.md](WRITING.md) before you write comments, commits, or PRs. Read [PROCESS.md](PROCESS.md) for the work model. An agent that reports a bug or asks for a feature in a GitHub Discussion follows [DISCUSSIONS.md](DISCUSSIONS.md).

## Commands

Use ztcl 1.0.0-beta.8 or later, and the ztk release that `.github/workflows/ci.yml` pins when item 48 adds it.

| Command | What it does |
|---|---|
| `ztcl test` | Runs the core, view model, and CLI tests of `tests/`. |
| `ztcl build` | Builds `build/cardbox` from `ztcl.project`. The folder is not in git. |
| `ztk --headless --exit-after-frames 2 main.tcl` | Starts the GUI of `main.tcl` for two frames. |
| `tools/test.sh` | Runs each test that the host can run. Item 12 adds it. |
| `tools/help.sh build/cardbox` | Checks the help texts. Item 12 adds it. |

## Rules

1. Run the tests of the files that you change while you work, and `ztcl test` before each commit. The tests must pass.
2. `core/` and `ui/model/` call no Tk command, read no clock, open no file, and use no random. A caller gives the time and the seed.
3. A capability enters `allow` of `ztcl.project` only with the feature that needs it. Section 6.11 of the spec gives the reason for each capability.
4. No real player, team, league, league mark, logo, card maker brand, or card picture goes into the repository. The sample names come only from `data/words.tcl`, and a test checks them.
5. No binary file and no generated file goes into git. `brand/mark.svg` is source text. The icons, the screenshots, the API map page, and the bundles come from a build.
6. Each file that shows an API starts with a header that gives `What this shows`, `APIs`, `Platforms`, and the SPDX line for MIT.
7. A stub says that it is a stub and names the item that replaces it.
8. A test uses made-up names. A function that must be stable gets a test that runs it twice, and an id function gets a test with one fixed value. A text input gets a test with text outside ASCII.
9. The name of a proc says what the proc returns. A test that is true for bad input has a name such as `HasControl`.
10. Each folder has one purpose and a `README.md` that states its purpose, its files, and its rules.
11. Add no dependency. Copy no code from a project with a copyleft license.

## Commits and merges

- Follow the commit rules in WRITING.md.
- Add no attribution lines, co-author lines, or session links.
- Merge by rebase only. Delete the branch at the merge.