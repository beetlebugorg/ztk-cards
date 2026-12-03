# Cardbox

**A collection of baseball cards, on each screen.** Cardbox is the sample app of ztk: one code base gives a desktop UI, a Tk mobile UI, native phone screens, and a command line program. Each file shows one API of ztk or ztcl.

**API map:** <https://beetlebug.org/ztk-cards/api-map/>

**Docs:** <https://beetlebug.org/ztk-cards/>

## Install

Install [ztcl](https://github.com/beetlebugorg/ztcl) and [ztk](https://github.com/beetlebugorg/ztk), then clone this repository:

```sh
git clone https://github.com/beetlebugorg/ztk-cards
cd ztk-cards
```

`ztcl` runs the core and the tests. `ztk` runs the GUI. `ztcl build` makes `build/cardbox` from `ztcl.project`.

## Example

A card is a dict. The model normalizes it and reports the errors. Save this as `example.tcl` in the root; the names are invented:

```tcl
source core/model.tcl
set card [cardbox::model::new player "Tavi Rook" set "Lanterns 1987" number 7]
cardbox::model::validate $card
;# {}
```

Run it, then run the tests:

```sh
ztcl --allow file,channels example.tcl
ztcl test
```

```sh
ztcl test
```

`main.tcl` starts the GUI when Tk is present and the CLI otherwise:

```sh
ztk main.tcl
```

## Documentation

- [API map](https://beetlebug.org/ztk-cards/api-map/): each API area and the file that shows it.
- [Install](https://beetlebug.org/ztk-cards/install/): ztcl, ztk, and the first run.
- [Tutorial](https://beetlebug.org/ztk-cards/tutorial/01-project/): the project, the model, the CLI, the view models, the Tk UIs, the switch, the native UI, and the bundles.
- [Guides](https://beetlebug.org/ztk-cards/guides/seam/): the seam, the switch, the native renderer, the sandbox, animation, and testing.
- [Reference](https://beetlebug.org/ztk-cards/reference/data/): the CLI, the store format, CSV, JSON, and the files.
- [docs/dev/spec.md](docs/dev/spec.md): the approved design and the 60 work items.

## Status

Cardbox is in design. The repository has the repo file set, the project and its start, the card model, and the folder READMEs. The items of section 12 of the spec add the CLI, the store, the view models, the UIs, the sample data, and the docs site. The [issues](https://github.com/beetlebugorg/ztk-cards/issues) and the milestone v0.1.0 hold the work.

## Contributing

A contribution starts in a [Discussion](https://github.com/beetlebugorg/ztk-cards/discussions): a bug with the steps that show it, or an idea with the use that you have for it. A maintainer makes an issue from the Discussion, and an AI agent of the project does the work. Do not open an issue or a pull request yourself. [CONTRIBUTING.md](CONTRIBUTING.md) has the steps, and [DISCUSSIONS.md](DISCUSSIONS.md) has what a discussion must give.

## Contact

Write to [opensource@beetlebug.org](mailto:opensource@beetlebug.org) about Cardbox. Start a [Discussion](https://github.com/beetlebugorg/ztk-cards/discussions) for a bug or a request, and report a security problem as [SECURITY.md](SECURITY.md) says.

## License

MIT. See [LICENSE](LICENSE).