# Security

## Report a problem

Report a security problem in private, with [a new security advisory](https://github.com/beetlebugorg/ztk-cards/security/advisories/new). Do not use a Discussion, an issue, or a pull request for it. Give the commit of Cardbox, the versions of ztcl and ztk, the platform, the UI, and the steps.

The project answers in the advisory. It gives no dates.

A problem of ztcl or ztk itself, such as a capability, a limit, or a native view, goes to the advisories of [ztcl](https://github.com/beetlebugorg/ztcl/security/advisories/new) or [ztk](https://github.com/beetlebugorg/ztk/security/advisories/new).

## What Cardbox can reach

Cardbox is a local collection app. It keeps the store and the photos of the user in the data folder of the app, outside the repository. Section 6.7 of [the spec](docs/dev/spec.md) gives the folder rule.

`ztcl.project` lists the capabilities of the app, and section 6.11 of the spec gives the reason for each one: `file`, `channels`, `clock`, `event`, `env`, `sensors`, `device`, `launch`, `notify`, and `socket`. The app does not use `exec`, `interp`, `thread`, or `random`. The art takes its seed from the id of a card.

The price sheet stays off until the user types a URL. Its tests use a loopback server only. The help link opens in the default app of the host through `launch`.

The core and the view models take the time and the seed from the caller. They read no clock, open no file, and use no random.

## In scope

- A store, a photo, an import, or an export that reads or writes outside the data folder that the user chose.
- A card id or a photo name that becomes a path.
- A price-sheet request that goes outside the network policy of the app.
- A link that opens without the action of the user.
- Text of a card that runs as code in a UI.
- A crash or a hang on a hostile CSV, JSON, or store file. The limits of ztcl must stop it.

## Out of scope

- A fault of ztcl, ztk, or a native view. Report it to the repository of that project.
- A file that the user chooses to open or export. The user gave that path.