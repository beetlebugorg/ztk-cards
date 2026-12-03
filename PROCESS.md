# Development process

Cardbox has the work model of ztcl: one owner, one coordinator, and workers. Each of them but the owner is an AI session. [PROCESS.md of ztcl](https://github.com/beetlebugorg/ztcl/blob/main/PROCESS.md) has the roles, the pace, and the loop of test and merge. This page gives what differs for Cardbox.

## The owner

The owner sets the goals and the order of the work, and makes each decision that changes the design, the security rules, the content rules, or the public text of the project. The decisions are in section 13 of [the spec](docs/dev/spec.md).

## The work items

The 60 rows of section 12 of the spec are the issues of milestone v0.1.0, in order. A worker takes one row, makes one branch, and opens one pull request that names the issue. The row gives the files and the check.

## The gate

Before each merge, the coordinator runs the gate on a tree with the open pull requests that are ready:

1. `ztcl test`.
2. The check of the row of the issue, such as `tools/help.sh build/cardbox` or a headless Tk test.
3. From item 48 on: the CI workflow on the pull request.
4. From item 49 on: `flight-manual build -strict` for each change of the docs.

A check that CI runs is also in the gate. The coordinator states in the pull request what ran and what did not run, for example "No emulator ran here."

## The merge

The coordinator reviews the diff, tests it, and merges by rebase. The merge deletes the branch. A worker does not merge and does not close an issue.

## Releases

A release has a tag `vX.Y.Z`, the notes from CHANGELOG.md, and the assets of section 10 of the spec. The coordinator makes the release when the owner asks. The hand checks on Windows, macOS, and Android run at each release, as section 13 D6 says.