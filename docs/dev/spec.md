# Spec: Cardbox, the sample app of ztk

State: approved by the owner on 2026-12-03, with the decisions of section 13.

## 1. Goal and the design rule

This repo is the reference app of ztk. One small, real app runs on Linux, macOS, Windows, iOS, Android, and the web. A command line program uses the same core and the same store. The repo has the full file set, the docs site, and the CI of the family standard (flight-manual#55).

The app is Cardbox, a collection of baseball cards. The repo is `beetlebugorg/ztk-cards`, and the program is `cardbox`. The license is MIT.

The design rules:

1. **Each feature shows an API.** A feature that shows nothing new goes out.
2. **The API map leads.** Each file that shows an API is small, starts with a header "What this shows", and is a page of the docs site. A reader finds the example of an API in less than one minute through the API map (section 9).
3. **A model of order.** Each folder has one purpose and a `README.md` that states it. Each file has one purpose. A name says what the file holds.

## 2. The rules of the content

- No real player, team, league, league mark, logo, or card maker brand. No real card picture.
- The sample data has invented players and teams. The names come from word lists in `data/words.tcl`: invented first names, last names, towns, and mascots. A person checks the lists one time by hand. A test checks that each sample name comes only from the lists.
- The app draws the card art on a canvas from a seed. The repo has no image file of a card.
- The photos of the user stay in the data folder of the app, outside the repo.
- No grading company has a name in the app. The grade is a generic scale, and "Graded by" is a free text field.
- No binary file and no generated file goes in git: no PNG, no icon file, no API map page, no screenshot. `brand/mark.svg` is source text and stays in git.

## 3. The UIs

| Where | UI | Made with |
|---|---|---|
| Linux, macOS, Windows, a wide window | Desktop | Tk: menu bar, sidebar of sets, grid, detail pane, keys |
| A narrow desktop window, the web on a phone, the preview `--ui mobile` | Tk mobile | Tk: tab bar, navigation stack, large rows |
| iOS and Android | Native mobile | The native views of ztk: `ztk::ios::` and `ztk::android::` tab screens, navigation stacks, list screens, form screens, alerts, and pickers |

The owner chose native views for iOS and Android in version 1, and Tk for each other place.

## 4. The features, and the API that each one shows

| Feature | What the user does | API |
|---|---|---|
| Collection | Sees the cards: a grid of drawn cards (desktop), rows (Tk mobile), or a native list (iOS, Android). | canvas, `ttk::treeview`, `ListScreen` |
| Card detail with flip | Opens a card. A tap flips it from front to back. | `ztk::animate` on canvas coords; on iOS in a `TkScreen` |
| Shared-element move | On the desktop, the card grows from the grid to the detail pane. | `ztk::snapshot`, `ztk::animate` |
| Foil shine | The shine on the card follows the tilt of the phone, or the pointer on a desktop. | `ztcl::motion`, `<Motion>` |
| Add and edit form | Adds a card: player, team, year, set, number, grade, sub-grades, graded by, value, want, notes. | Tk fields, or native `TextField`, `Switch`, and choice alerts, from one form spec |
| Search, filter, sort | Types a query, such as `team:Herons grade>=8 want`. Sorts by number, year, grade, or value. | the filter model; `ListScreen -search` |
| Sets | Sees each set with a count: "18 of 24". A full set plays a short celebration. | `ztk::animate`, `ztcl::device haptic` |
| Want list | Marks a card as wanted with a swipe action or a check. | `ListScreen` actions |
| Value total | Sees the total value of the collection and of each set. | core math, msgcat |
| Grade | Gives a grade from 1 to 10 in half steps, with a label, and four sub-grades. A badge shows on the card. | canvas badge, the core rule |
| Centering tool | Drags four guide lines on a photo. The app gives the ratio (for example 55/45) and the centering sub-grade. | canvas items, drag by finger and mouse |
| Photos | Adds a front and a back photo from a file, a drop, or the photo picker of the phone. | `tk_getOpenFile`, `ztk::dnd`, `ztk::ios::photos`, `ztk::android::photos` |
| Import and export | CSV and JSON in and out. Import runs under a compute limit and a memory limit. | `ztcl::json`, `ztk::limit`, file dialogs |
| Checklist PDF | Exports a set as a PDF checklist. | `ztcl::pdf` |
| Price sheet | Fetches a JSON price sheet from a URL that the user types. It is off until the user types a URL. Tests use a server on the loopback address. | `http`, `ztcl::tls`, the network policy |
| Settings | Language (English, Spanish), theme, reduced motion, UI mode, data folder. | msgcat, `ztk::style scheme`, `ztk::animate reduce` |
| Copy a card as text | Copies one line about the card. | `clipboard` |
| Help link | Opens the docs site. | `ztcl::open` |
| Recent files | Recent imports show in the File menu and in the menu of the system. | `ztk::recent` |

Out of version 1, because ztk has no API yet or the feature shows nothing new: printing (the PDF covers it), deep links, the share sheet, and the camera. Section 11 lists the gap issues.

## 5. What ztk has for native views today

The facts come from the ztk docs (`docs/commands/ios/`, `docs/commands/android/`, `docs/dev/native-mobile-ui.md`) and the source on 2026-12-03.

| Part | iOS | Android |
|---|---|---|
| Root | `ztk::ios::app root OBJ`: in place of the Tk window | `ztk::android::app root OBJ`: a window over the Tk window; `app root` with no object shows the Tk window again |
| Tabs | `TabScreen` with `add CHILD -title -symbol` | `TabScreen`, tab bar at the bottom |
| Navigation | `NavigationStack` with push, pop, back swipe | `NavigationStack` with a toolbar and Back |
| Form screen | `Screen` with `add label|button|switch|textfield|textview|datepicker|stack` | the same |
| List | `ListScreen`: sections, rows with `-text`, `-detail`, `-symbol`, `-accessory`, `-indent`; swipe actions; search; drag to reorder | the same, with no symbol and no drag; actions show in a menu |
| Tk in a native screen | `TkScreen`: the whole Tk window as one screen; only one at a time | No: the class exists, and its `new` gives an error |
| Alerts and choices | `ztk::ios::alert`: an alert or an action sheet | `ztk::android::alert`: an alert or a list of choices |
| Photo picker | `ztk::ios::photos` | `ztk::android::photos` |
| Test driving | `invoke`, `invokeAction`, `invokeSearch`, `cget` | the same |
| On a desktop and headless | the namespaces are absent | the same |

What is not there: an image in a list row, buttons in the navigation bar, a modal sheet, a picker or segmented control, a keyboard kind of a text field (number, decimal), pull to refresh, row insert and delete animations, a Tk view inside a native screen (`add tkview` of the design), a screen reader for the Tk part of a phone app (ztk#320), and a script-visible fake of the native views for a headless test. The fakes exist only in the Zig unit tests of ztk.

The iOS and Android classes have the same names and the same methods. So one native renderer serves both, with the namespace as a variable.

## 6. Architecture

### 6.1 The seam: view models and renderers

ztk has no layer that maps Tk widgets to native views. The native classes have their own API. So a "shared component" in this app is **one view model and two renderers**:

- The **view model** is pure Tcl with no Tk and no native call. It gives the data and the behavior of a screen: the sections and the rows, the text of each row, the actions, the fields of a form with their kinds, choices, and checks, and the intents of navigation ("open card 12", "back", "show the set Lanterns 1987").
- The **Tk renderer** draws a view model with Tk widgets: in the desktop layout or the Tk mobile layout.
- The **native renderer** draws the same view model with `ListScreen`, `Screen`, and alerts.

Each renderer is thin. The tests of the view models run with `ztcl test` and no capability, so the behavior of each UI has tests in CI on each OS.

The card view (the canvas art, the flip, the shine, the badge) and the centering tool are Tk only. They are canvas drawing, and a native view cannot draw them. On iOS they show in the one `TkScreen` of the app. On Android they show in the Tk window through `ztk::android::app root` with no object, with a Tk back button, until ztk gives Android a `TkScreen` (gap ztk#910).

### 6.2 The layers

```text
core/           the model, the rules, the store, import and export. No UI.
cli/            the command line program. Uses core/.
ui/model/       the view models. No Tk, no native call. Uses core/.
ui/tk/parts/    the Tk parts of both Tk layouts: card view, form, filter bar, theme.
ui/tk/desktop/  the Tk desktop layout.
ui/tk/mobile/   the Tk mobile layout: the web on a phone, a narrow window, the preview.
ui/native/      the native renderer for iOS and Android.
ui/services/    the services of the platform: photos, tilt, feedback, links.
ui/switch.tcl   the switch rule.
ui/app.tcl      the start of the GUI.
main.tcl        starts the CLI or the GUI.
```

The rules of the layers:

1. `core/` and `ui/model/` call no Tk command and read no clock. A caller gives the time and the seed.
2. A renderer calls `ui/model/` and `ui/services/`. It does not call another renderer. One exception: the native renderer shows the Tk card view of `ui/tk/parts/`.
3. A renderer keeps no state that a switch can lose. The state is in the session of `ui/model/session.tcl`.
4. Each file that shows an API starts with this header:

```tcl
# What this shows: the photo picker of each platform.
# APIs: tk_getOpenFile, ztk::dnd read, ztk::ios::photos, ztk::android::photos
# Platforms: each; the picker of the phone on iOS and Android.
# SPDX-License-Identifier: MIT
```

### 6.3 The tree

Each top folder has a `README.md` with its purpose, its files, and its rules.

```text
README.md               the repo front; the API map is the first link
ztcl.project            the project: kind app, main main.tcl
main.tcl                starts the CLI or the GUI
core/
  README.md
  model.tcl             the card record, validation, ids
  grade.tcl             the scale, the labels, the sub-grade rule, centering
  value.tcl             value by grade, totals
  filter.tcl            the query language, filter, sort
  sets.tcl              sets, completion counts, the want list
  store.tcl             the JSON store, safe write, schema version, memory store
  paths.tcl             the data folder rule
  csvio.tcl             CSV in and out
  jsonio.tcl            JSON in and out
  checklist.tcl         the PDF checklist
  prices.tcl            the price sheet
  sample.tcl            the sample collection from data/
cli/
  README.md
  cli.tcl               the commands and the help texts
ui/
  README.md             the seam, the layers, the switch
  app.tcl               the start of the GUI
  switch.tcl            the switch rule
  model/
    README.md
    session.tcl         the session and the navigation intents
    collection.tcl      the rows of the collection, search, actions
    card.tcl            the detail of one card
    form.tcl            the form spec: fields, kinds, choices, checks, save
    sets.tcl            the sets screen
    settings.tcl        the settings screen
  tk/
    README.md
    parts/
      cardview.tcl      the drawn card, the badge, the photo mark, the flip
      shine.tcl         the foil shine
      motion.tcl        the shared-element move, insert and remove, celebrate
      centering.tcl     the centering tool
      form.tcl          the Tk form from the form spec
      filterbar.tcl     the filter bar
      theme.tcl         the stylesheet, dark and light, touch sizes
      i18n.tcl          msgcat
      limits.tcl        import under ztk::limit
    desktop/
      window.tcl        the panes and the grid
      menus.tcl         the menu bar, the keys, recent files
      drop.tcl          drops of files
    mobile/
      shell.tcl         the tab bar and the navigation stack
      list.tcl          the rows, pull to refresh
      detail.tcl        the detail and the edit screen
      insets.tcl        the insets and the soft keyboard
  native/
    README.md
    views.tcl           the iOS or Android namespace, feature checks
    shell.tcl           the tab screen and the navigation stacks
    collection.tcl      the ListScreen of the collection
    card.tcl            the card screen: TkScreen on iOS, the Tk window on Android
    form.tcl            the native form from the form spec
    sets.tcl            the sets and settings screens
  services/
    README.md
    photos.tcl          the photo source of each platform
    tilt.tcl            the tilt source: motion sensors or the pointer
    feedback.tcl        haptics, the notification, the toast
    links.tcl           the help link
msgs/
  README.md
  en.msg es.msg         the texts
assets/
  README.md
  app.css               the stylesheet
data/
  README.md
  words.tcl             the invented names
  sample.json           the sample sets and cards
brand/
  mark.svg              the mark
tests/
  README.md
  core/*.test           core tests (ztcl test)
  model/*.test          view model tests (ztcl test)
  cli/*.test            CLI tests
  tk/*.tcl              Tk UI tests (ztk --headless)
  native/*.tcl          native UI tests (Simulator, emulator)
  data/                 test files
tools/
  README.md
  test.sh               runs each test that this host can run
  help.sh               the check of --help
  native-test.sh        the native tests on a Simulator or an emulator
  shots.tcl             the screenshots of the docs
  icon.tcl              the PNG icon from the mark, at build time
  apimap.tcl            the API map page, at docs build
  api-areas.txt         the API areas that must have a file
  bundle.sh             the bundle of each target
docs/                   the site pages (section 9)
site.fm                 the site file of Flight Manual
```

### 6.4 The switch rule

**The rule.** On iOS and Android the app uses the native UI. Elsewhere it uses the Tk mobile layout when the window is less than 600 logical pixels wide, and the desktop layout otherwise.

Details:

1. The override comes first: the flag `--ui desktop|mobile|native|auto`, then the variable `CARDBOX_UI`, then the setting, then `auto`. `--ui mobile` on iOS or Android gives the Tk mobile layout, for a comparison.
2. `auto` on a desktop and on the web reads the width of `.` in logical pixels. The switch to the Tk mobile layout happens below 600. The switch back happens at 680 or more. The gap stops a flip back and forth at the edge.
3. The rule runs at the start, and 150 ms after the last `<Configure>` of `.`.
4. The input kind, `touch` or `pointer`, sets the touch sizes of the Tk layouts. It comes from `tk touchscreen`, or from the flag `--touch`.
5. The platform also chooses details: Command or Control in the keys, the native menu bar, the photo source, and haptics.
6. A live switch happens only between the two Tk layouts. It saves the session, destroys the UI frame, builds the other layout, and puts the session back. It plays no animation.
7. The native UI does not switch. An iPad and an Android tablet use the native UI too.

The facts and their source today:

| Fact | Source today | Gap |
|---|---|---|
| iOS or Android | `namespace exists ztk::ios`, `namespace exists ztk::android` | No one command for the platform (ztk#896). |
| Window width, logical px | `winfo width .`, `<Configure>` on `.` | none |
| Touch screen | `tk touchscreen`: 1 on iOS and Android, 0 elsewhere | The web gives 0 on a phone (ztk#897). Headless gives 0, and a script cannot change it (ztk#898). |
| Insets and soft keyboard | `tk insets`, `<<Insets>>` | none |
| Reduced motion | `ztk::animate reduce` | none |
| Dark mode | `ztk::style scheme`, `<<SchemeChanged>>` | none |
| Width rules in a stylesheet | none | No `@media (max-width: ...)` (ztk#899). The app sets a style class on `.` in place of it. |

### 6.5 The preview of the mobile UI on a desktop

`ztk run --ui mobile` shows the Tk mobile layout in a window of 390 by 844. It is a stand-in. It has the same view models, the same tabs, the same screens, and the same navigation as the native UI, but not the native look. The tests of the view models and of the Tk mobile layout run in CI. The native renderer runs only on a Simulator, an emulator, or a phone until ztk gives a fake of the native views to a script (gap ztk#918). With ztk#918, CI runs the native tests on Linux too.

### 6.6 One project, two programs

ztcl#1373 is open: a project cannot have a ztk part. Until it closes, the repo has one `ztcl.project` with `kind app` and one `main.tcl`:

```tcl
# main.tcl: the GUI when Tk is present, else the CLI.
if {[info commands tk] ne ""} {
    source [file join [file dirname [info script]] ui app.tcl]
    cardbox::ui::start $argv
} else {
    source [file join [file dirname [info script]] cli cli.tcl]
    exit [cardbox::cli::main $argv]
}
```

- `ztcl run list`, `ztcl build`, and `build/cardbox list` run the CLI.
- `ztk run` runs the GUI.
- `tools/bundle.sh TARGET` runs `ztk bundle` with the files of the project, because `ztk bundle` does not read a project file (ztk#906).
- The one `allow` list is the union of the needs of the CLI and the GUI (ztcl#1373). The sandbox page says so.

### 6.7 The store and the data folder

The store is a folder of JSON files: `collection.json`, `sets.json`, `prices.json`, and `photos/`. ztcl has no `sqlite` command in this version. A write goes to a new file, then `file rename` puts it in place. The store has a schema version. `core/store.tcl` has a memory store for the tests.

The data folder, first match wins:

1. The flag `--data DIR`.
2. The variable `CARDBOX_DATA` (needs `env`).
3. `tk appdata` when it is not empty (iOS, Android).
4. The default folder of the user on a desktop: `$XDG_DATA_HOME/cardbox`, `~/Library/Application Support/Cardbox`, or `%APPDATA%\Cardbox`. This needs `env` today (ztk#905, ztcl#1384).
5. On the web: a store in memory with the sample. Import by drop works. A reload loses the data (ztk#902).

The CLI and the desktop GUI use the same folder.

### 6.8 Photos

| Platform | Source | API |
|---|---|---|
| Linux, macOS, Windows | file dialog, or a drop on the card | `tk_getOpenFile`, `tkdnd::drop_target`, `ztk::dnd read` |
| iOS | the photo picker | `ztk::ios::photos -format original` |
| Android | the photo picker | `ztk::android::photos` |
| Web | a drop on the card | `ztk::dnd read` |
| Camera | none | ztk#901 |

The app copies each photo into `photos/ID-front.EXT` and `photos/ID-back.EXT`. A photo shows at its full size in a scrolled canvas. The app cannot make a thumbnail, crop, or turn a photo: ztk has no `photo copy` (ztk#752), no scale of a photo, and no `photo write` (ztk#864). A native list row cannot show an image (ztk#911). Until then, a row and a grid cell show the drawn card or a photo mark.

ztk-image today: a build with no decoder yet. Its plan has formats, metadata, and color, and later resize, crop, rotate, and flip. The app needs resize for thumbnails, crop, rotate by 90, a small free rotation, and the EXIF orientation of a phone photo.

### 6.9 The grade

| Grade | Label |
|---|---|
| 10 | Pristine |
| 9.5 | Gem Mint |
| 9 | Mint |
| 8.5, 8 | Near Mint-Mint |
| 7.5, 7 | Near Mint |
| 6.5, 6 | Excellent-Mint |
| 5.5, 5 | Excellent |
| 4.5, 4 | Very Good-Excellent |
| 3.5, 3 | Very Good |
| 2.5, 2 | Good |
| 1.5 | Fair |
| 1 | Poor |

- Each card has an optional grade, four optional sub-grades (corners, edges, surface, centering), and a free "Graded by" text.
- The suggested grade: the mean of the sub-grades, cut down to a half step, and no more than the lowest sub-grade plus 1. The user can type another grade.
- Centering: the ratio of the larger border to the sum, on the worse axis. 55/45 or better gives 10, 60/40 gives 9, 65/35 gives 8, 70/30 gives 7, 80/20 gives 6, 85/15 gives 5, 90/10 gives 4, worse gives 3. The table is invented for the sample, and the docs say so.
- Value: the base value times the factor of the grade (an invented table from 0.2 at grade 1 to 8 at grade 10). A value by hand wins.
- On a native form, the grade is a button that opens a choice alert with the 19 grades, because ztk has no native picker yet (ztk#916).

### 6.10 The animations

| Animation | Where | How | API |
|---|---|---|---|
| Flip | Tk card view, each UI | The width of each vector item goes to 0 around the center, the face changes, and the width comes back. 2 x 160 ms. | `ztk::animate {.c tag} -coords` |
| Shared-element move | Tk desktop | `ztk::snapshot` of the grid cell, moved to the detail with `-coords` | `ztk::snapshot`, `ztk::animate` |
| Shine | Tk card view, each UI | A light band moves with the tilt angle | `ztcl::motion watch accelerometer`, `<Motion>`; alpha fill is ztk#908 |
| Insert and remove | Tk layouts | A row grows from 0 height, or shrinks | `ztk::animate` |
| Pull to refresh | Tk mobile | A drag down at the top reloads the store | `<B1-Motion>`, `ztk::animate` |
| Set complete | each UI | Drawn stars rise and fade in Tk; a haptic on a phone; a notification on macOS | `ztk::animate`, `ztcl::device haptic`, `ztcl::notify` |
| Push and pop | native | the slide of the system | `NavigationStack` |

With `ztk::animate reduce` at 1, each one shows its end state at once, and the shine stays still. A test runs each Tk animation with reduce at 0 and at 1, and the end state is the same. The native list has no insert or remove animation (ztk#915) and no pull to refresh (ztk#914) yet.

### 6.11 The capabilities (the sample of the sandbox)

| Capability | Why | Files |
|---|---|---|
| `file`, `channels` | The store, the photos, import and export. | `core/store.tcl`, `ui/services/photos.tcl` |
| `clock` | The date of a new card. `core/` takes the time as an argument. | `ui/app.tcl`, `cli/cli.tcl` |
| `event` | `after` for the debounce of the switch. | `ui/switch.tcl` |
| `env` | The default data folder on a desktop, and `CARDBOX_DATA`. It goes when ztk#905 and ztcl#1384 close. | `core/paths.tcl` |
| `sensors` | The tilt shine on a phone. | `ui/services/tilt.tcl` |
| `device` | Haptics on a phone. | `ui/services/feedback.tcl` |
| `launch` | The help link. | `ui/services/links.tcl` |
| `notify` | The set celebration on macOS. | `ui/services/feedback.tcl` |
| `socket` | The price sheet, with the loopback policy in tests. | `core/prices.tcl` |

Not used, and the sandbox page says why: `exec`, `interp`, `thread`, `random` (the art uses a seed from the card id), and `package` beyond the built-in modules.

## 7. The CLI

The same core and the same store. The help follows the standard: `usage: cardbox ...`, exit 0 for `--help` and `-h`, exit 2 and `cardbox: unknown flag X` for an unknown flag. `tools/help.sh` checks each command.

```text
usage: cardbox [--data DIR] COMMAND [ARG...]
       cardbox add --player NAME --set SET --number N [--team T] [--year Y]
                   [--grade G] [--value V] [--want]
       cardbox list [--set SET] [--sort KEY] [--json]
       cardbox find QUERY [--sort KEY] [--json]
       cardbox set list | set show SET | set add NAME --size N
       cardbox value [--set SET] [--json]
       cardbox import FILE [--format csv|json] [--dry-run]
       cardbox export FILE [--format csv|json|pdf] [--set SET] [--query QUERY]
       cardbox sample [--force]
       cardbox --help | -h | --version
```

- `QUERY` is the query language of `core/filter.tcl`: words, `key:value`, `grade>=8`, `year<1990`, `want`, and `photo`.
- `--json` gives JSON for a script. The default output is a plain table.
- Exit codes: 0 done, 1 an error of the data (with the line of the file), 2 a bad use.
- Each command has a reference page in `docs/reference/cli/`, in the ztcl entry format, with examples that CI runs.

## 8. Tests

| Kind | How | Where it runs |
|---|---|---|
| Core | `ztcl test`, no capability, memory store | CI, each OS |
| View models | `ztcl test` on `tests/model/`: each screen, each action, each navigation intent | CI, each OS |
| Store on disk | `ztcl --allow file,channels` on `tests/core/store-file.test`, until ztcl#1371 | CI, each OS |
| CLI | `tests/cli/*.test` runs `build/cardbox` in a temp folder; `tools/help.sh` | CI, each OS |
| Tk UI, both layouts | `ztk --headless main.tcl --ui desktop` and `--ui mobile --touch` with `tests/tk/*.tcl`: `ztk::inject` taps and keys, `ztk::tree` checks, the live switch with the session kept | CI, each OS |
| Tk animations | reduce at 0 and at 1; `ztk::clock` moves the time | CI |
| Native UI | `tools/native-test.sh`: `ztk --ios` on the Simulator, `ztk --android` on an emulator, with `tests/native/*.tcl`. The scripts drive the views with `invoke`, `invokeAction`, and `invokeSearch`, and print one line for each check. | By hand at each release on the Mac (iOS) and on an Android emulator or phone. In CI when ztk#918 closes. |
| Screenshots | `tools/shots.tcl`: Tk desktop 1280 x 800 and Tk mobile 390 x 844, scale 2, light and dark. Native shots come from `tools/native-test.sh` (`simctl io screenshot`, `adb exec-out screencap`) at a release, and the docs build uses them only when they exist. | docs workflow, Linux; native shots by hand |
| Bundles | `tools/bundle.sh` for each target | CI: Linux for Linux, Android, and wasm; macOS for macOS and the iOS Simulator; Windows for Windows |
| Content | Each sample name comes from `data/words.tcl`. | CI |
| API map | `tools/apimap.tcl --check`: each area of `tools/api-areas.txt` has a file with a header. | CI |

What CI cannot run, and the hand check before each release:

- The native UI on the iOS Simulator, an iPhone, an iPad, an Android emulator, and an Android phone: the lists, the search, the swipe actions, the forms, the pickers, the card screen, haptics, tilt, VoiceOver, TalkBack, insets, and rotation.
- The native menus, file dialogs, drops from the system, and `ztk::recent` on Windows and macOS.
- Signed store builds: none in version 1. The APK has the debug key. iOS has a Simulator build.
- Windows on arm64: no ztcl release for it.

The release checklist is `docs/dev/release-checks.md`, with one line for each item above.

## 9. Docs site

Flight Manual with the style `beetlebug` and `site.fm`. The pages:

| Group | Page | Content |
|---|---|---|
| Start | `docs/README.md` | What the app is, a picture of each UI side by side, the API map link. |
| Start | `docs/api-map.md` (made at the docs build) | One row for each area: the area, the APIs, the file, the platforms. Each file is a page too. |
| Start | `docs/install.md` | Get ztcl and ztk, clone, `ztk run`, `ztcl run list`. |
| Start | `docs/try.md` | The app in the page (the wasm build). The web store keeps no data. |
| Tutorial | `docs/tutorial/01-project.md` to `08-ship.md` | 1 the project and `main.tcl`; 2 the card model and its tests; 3 the CLI; 4 the view models; 5 the Tk card view and the desktop layout; 6 the Tk mobile layout and the switch; 7 the native UI; 8 photos, grades, animations, and the bundles. Each step ends with a command that the reader runs. |
| Guides | `docs/guides/seam.md` | View models and renderers: what is shared, what is not, and why. |
| Guides | `docs/guides/switching.md` | The switch rule, the facts, the session, the preview. |
| Guides | `docs/guides/native.md` | The native renderer: one renderer for iOS and Android, the card screen, the limits of today. |
| Guides | `docs/guides/sandbox.md` | Each capability, why, and the file. |
| Guides | `docs/guides/animation.md` | The animations and reduced motion. |
| Guides | `docs/guides/testing.md` | Core, view models, CLI, Tk headless, native, screenshots. |
| Platforms | `docs/platforms/linux.md`, `macos.md`, `windows.md`, `ios.md`, `android.md`, `web.md` | Build, run, bundle, sign, ship, and what differs. |
| Reference | `docs/reference/cli/*.md` | One entry for each command. |
| Reference | `docs/reference/data.md` | The store format, the CSV columns, the JSON schema. |
| Reference | `docs/reference/files.md` | Each folder and file and its layer. |

The API areas of `tools/api-areas.txt`, and the file of each:

| Area | File | Status |
|---|---|---|
| Widgets (ttk, treeview, panedwindow) | `ui/tk/desktop/window.tcl` | today |
| Canvas drawing | `ui/tk/parts/cardview.tcl` | today |
| Native tabs and navigation | `ui/native/shell.tcl` | today |
| Native lists, search, swipe actions | `ui/native/collection.tcl` | today, no row image (ztk#911) |
| Native forms | `ui/native/form.tcl` | today, no picker (ztk#916) |
| Tk inside a native app | `ui/native/card.tcl` | iOS today; Android ztk#910 |
| Images and photos | `ui/services/photos.tcl` | today, no scale (ztk#752, ztk#864) |
| Styling, fonts, dark and light | `ui/tk/parts/theme.tcl`, `assets/app.css` | today |
| Animation and reduced motion | `ui/tk/parts/motion.tcl` | today |
| Touch and gestures | `ui/tk/mobile/list.tcl` | today |
| Insets and soft keyboard | `ui/tk/mobile/insets.tcl` | today |
| Keys and menus | `ui/tk/desktop/menus.tcl` | today |
| Dialogs and alerts | `ui/services/photos.tcl`, `ui/native/form.tcl` | today |
| Files and the store | `core/store.tcl` | today |
| Motion sensors | `ui/services/tilt.tcl` | today, iOS and Android |
| Haptics and notifications | `ui/services/feedback.tcl` | haptics on phones; notifications on macOS (ztk#909) |
| JSON | `core/jsonio.tcl` | today |
| HTTP, TLS, network policy | `core/prices.tcl` | today; policy key in a built program is ztcl#1370 |
| Limits | `ui/tk/parts/limits.tcl` | today |
| msgcat | `ui/tk/parts/i18n.tcl` | today |
| Accessibility | `ui/native/views.tcl`, `ui/tk/desktop/window.tcl` | native labels today; Tk on a phone is ztk#320 |
| Clipboard | `ui/tk/parts/cardview.tcl` | today |
| Drag and drop | `ui/tk/desktop/drop.tcl` | today |
| PDF | `core/checklist.tcl` | native targets only (ztcl#1385) |
| Open a link | `ui/services/links.tcl` | today |
| Recent documents | `ui/tk/desktop/menus.tcl` | Windows and macOS |
| View models | `ui/model/collection.tcl` | today |
| Capabilities | `ztcl.project`, `docs/guides/sandbox.md` | today |
| Headless tests | `tests/tk/run.tcl` | today |
| Camera, share sheet, deep links | none | ztk#901, ztk#903, ztk#904 |

## 10. Repo front, CI, and release

- The files from Flight Manual `templates/repo` (flight-manual#62): README in the ztcl sections, LICENSE, AGENTS.md, WRITING.md, PROCESS.md, CONTRIBUTING.md, DISCUSSIONS.md, SECURITY.md, CHANGELOG.md, the discussion forms, `.github/ISSUE_TEMPLATE/config.yml`, `.gitignore` (as jcode, plus `*.apk`, `*.app`, `*.wasm`).
- Repo settings: rebase merge only, delete the branch at merge, no wiki, homepage `https://beetlebug.org/ztk-cards/`.
- `ci.yml` "CI": a matrix of five OS targets. Steps: get the ztcl and ztk releases with the SHA256SUMS check, `ztcl build`, `tools/test.sh`, `tools/help.sh`, the doc examples, the Tk UI tests, the bundle of the target of the runner.
- `docs.yml` "Docs", jobs `build` and `deploy`: shots, the wasm build for `try.md`, `tools/apimap.tcl`, `flight-manual build -strict`.
- `release.yml`: at a tag `vX.Y.Z`: `cardbox-VERSION-ARCH-OS.tar.gz` (a `.zip` on Windows), the macOS `.app` in a `.tar.gz`, the Android `.apk` with the debug key, the wasm file, and `SHA256SUMS`.
- The pins: `ZTCL_VERSION` and `ZTK_VERSION` in the workflows, at the latest release.

## 11. Gaps: issues in other repos

ztk, general (G):

| Id | Title |
|---|---|
| ztk#896 | A command for the platform and the form of the device (planned as `ztk::platform os` and `form` in `docs/dev/native-mobile-ui.md`) |
| ztk#897 | `tk touchscreen` on the web on a touch device |
| ztk#898 | Headless flags for a touch screen and a window size |
| ztk#899 | Stylesheet `@media` rules for width and pointer |
| ztk#900 | Resize, crop, rotate, and the EXIF orientation of a photo (with ztk-image) |
| ztk#901 | Camera capture on iOS and Android |
| ztk#902 | The web: a file picker, a download, and a store that stays |
| ztk#903 | A share sheet |
| ztk#904 | Open a link or a file into the app |
| ztk#905 | `tk appdata` on a desktop |
| ztk#906 | `ztk bundle` from `ztcl.project` |
| ztk#907 | `ztk bundle --icon` takes SVG |
| ztk#908 | Canvas fill with alpha |
| ztk#909 | `ztcl::notify` on iOS, Android, Windows, and Linux |

Existing ztk issues that the app needs: ztk#752 (`photo copy`), ztk#864 (the whole image command), ztk#757 (a test runner for an app), ztk#758 (the network policy of a native app), ztk#320 (screen readers, also for Tk on a phone).

ztk, native views (N):

| Id | Title |
|---|---|
| ztk#910 | Android: a `TkScreen` |
| ztk#911 | An image in a row of a `ListScreen` |
| ztk#912 | Buttons in the navigation bar of a screen |
| ztk#913 | A screen as a modal sheet |
| ztk#914 | Pull to refresh on a `ListScreen` |
| ztk#915 | Insert and delete of rows with the animation of the system |
| ztk#916 | A native picker and a segmented control |
| ztk#917 | The keyboard kind of a text field |
| ztk#918 | A fake of the native views for a script in the headless backend |
| ztk#919 | An image view in a `Screen` |

ztcl: ztcl#1384 a per-user data folder with no `env`; ztcl#1385 `ztcl::pdf` in the WebAssembly build. Comments on ztcl#1370, ztcl#1371, and ztcl#1373.

Flight Manual: flight-manual#68 a page from a source file; flight-manual#69 a live app on a page.

ztk-image: ztk-image#19 has the needs of section 6.8.

## 12. Tickets

The tickets are issues of this repo in the milestone v0.1.0, in the order of this table. "ergo": a cheap worker can do it from the ticket. "core": needs design judgment. W: needs the Windows machine. M: needs the Mac. A: needs an Android emulator or phone.

| # | Kind | Min | Title | Files | Check |
|---|---|---|---|---|---|
| 1 | ergo | 60 | The repo front and the folder READMEs | the files of section 10; a `README.md` in each top folder of 6.3 | the file list of 6.3 and 10 |
| 2 | ergo | 30 | The project and the start | `ztcl.project`, `main.tcl`, `brand/mark.svg` | `ztcl run --help` exits 0; `ztk --headless --exit-after-frames 2 main.tcl` exits 0 |
| 3 | core | 90 | The card model | `core/model.tcl`, `tests/core/model.test` | `ztcl test` |
| 4 | core | 60 | The grade | `core/grade.tcl`, `tests/core/grade.test` | one test for each row of the tables of 6.9 |
| 5 | ergo | 45 | Value | `core/value.tcl`, `tests/core/value.test` | `ztcl test` |
| 6 | core | 90 | The filter model | `core/filter.tcl`, `tests/core/filter.test` | 30 query cases |
| 7 | ergo | 60 | Sets and the want list | `core/sets.tcl`, `tests/core/sets.test` | `ztcl test` |
| 8 | core | 90 | The store and the data folder | `core/store.tcl`, `core/paths.tcl`, tests | `ztcl test`; the file test with `--allow file,channels` |
| 9 | ergo | 60 | CSV and JSON in and out | `core/csvio.tcl`, `core/jsonio.tcl`, tests, `tests/data/` | `ztcl test` |
| 10 | ergo | 60 | The sample data | `data/words.tcl`, `data/sample.json`, `core/sample.tcl`, test | the name test; a person reads the word lists |
| 11 | ergo | 60 | The PDF checklist | `core/checklist.tcl`, test | the page count and the text |
| 12 | ergo | 90 | The CLI | `cli/cli.tcl`, `tests/cli/`, `tools/help.sh`, `tools/test.sh` | `tools/test.sh`; `tools/help.sh build/cardbox` |
| 13 | ergo | 60 | The CLI reference | `docs/reference/cli/*.md` | the doc examples run |
| 14 | core | 90 | The session and the navigation intents | `ui/model/session.tcl`, `tests/model/session.test` | `ztcl test` |
| 15 | core | 90 | The collection view model | `ui/model/collection.tcl`, test | sections, rows, search, actions in `ztcl test` |
| 16 | core | 60 | The card view model | `ui/model/card.tcl`, test | `ztcl test` |
| 17 | core | 90 | The form spec | `ui/model/form.tcl`, test | each field kind, choice, check, and save |
| 18 | ergo | 60 | The sets and settings view models | `ui/model/sets.tcl`, `ui/model/settings.tcl`, tests | `ztcl test` |
| 19 | core | 90 | The switch rule | `ui/switch.tcl`, `ui/app.tcl`, `tests/tk/switch.tcl` | headless: 1280, 500, 700 give desktop, mobile, desktop; 620 holds |
| 20 | ergo | 60 | Theme and msgcat | `ui/tk/parts/theme.tcl`, `assets/app.css`, `ui/tk/parts/i18n.tcl`, `msgs/` | headless: `--dark` and `es` change colors and texts |
| 21 | core | 120 | The card view | `ui/tk/parts/cardview.tcl`, test | headless test; a screenshot of three cards looks right to a person |
| 22 | core | 90 | Flip, shared-element move, insert and remove | `ui/tk/parts/motion.tcl`, test | headless with `ztk::clock`, reduce 0 and 1 |
| 23 | ergo | 60 | Shine and tilt | `ui/tk/parts/shine.tcl`, `ui/services/tilt.tcl` | headless test with a fake tilt; M: on an iPhone |
| 24 | ergo | 90 | The Tk form | `ui/tk/parts/form.tcl`, test | a bad year shows the message; a good card saves |
| 25 | ergo | 45 | The filter bar | `ui/tk/parts/filterbar.tcl`, test | headless test |
| 26 | core | 120 | The desktop layout | `ui/tk/desktop/window.tcl`, test | headless test; screenshot |
| 27 | ergo | 60 | Menus, keys, and recent files | `ui/tk/desktop/menus.tcl`, test | headless test; W and M: native menus by hand |
| 28 | ergo | 45 | Drops on the desktop | `ui/tk/desktop/drop.tcl`, test | a CSV drop imports; an image drop sets a photo |
| 29 | ergo | 90 | The Tk mobile shell | `ui/tk/mobile/shell.tcl`, `ui/tk/mobile/insets.tcl`, test | headless `--ui mobile --touch`: tab, push, back |
| 30 | ergo | 90 | The Tk mobile list and detail | `ui/tk/mobile/list.tcl`, `ui/tk/mobile/detail.tcl`, test | headless: search, open, edit, pull to refresh |
| 31 | core | 30 | The live switch keeps the session | `ui/switch.tcl`, `tests/tk/live.tcl` | open a card, resize to 500, the same card shows |
| 32 | core | 60 | The native views adapter | `ui/native/views.tcl`, `ui/native/README.md` | M: loads on the Simulator; A: on an emulator |
| 33 | core | 90 | The native shell | `ui/native/shell.tcl`, `tests/native/shell.tcl` | M and A: four tabs, push, back |
| 34 | core | 90 | The native collection list | `ui/native/collection.tcl`, test | M and A: search, swipe Want, swipe Delete |
| 35 | core | 90 | The native card screen | `ui/native/card.tcl`, test | M: `TkScreen` with the card and the flip; A: the Tk window and back |
| 36 | ergo | 90 | The native form | `ui/native/form.tcl`, test | M and A: fill, choose a grade, save, the error of a bad year |
| 37 | ergo | 60 | The native sets and settings screens | `ui/native/sets.tcl`, test | M and A |
| 38 | ergo | 60 | The native test runner | `tools/native-test.sh` | M: Simulator; A: emulator; one line for each check |
| 39 | ergo | 60 | Photos | `ui/services/photos.tcl`, test | headless with a test file; M and A: the pickers |
| 40 | core | 90 | The centering tool | `ui/tk/parts/centering.tcl`, test | a drag test gives 60/40 and 9 |
| 41 | ergo | 45 | Feedback and links | `ui/services/feedback.tcl`, `ui/services/links.tcl` | headless toast; M: haptic and notification |
| 42 | ergo | 45 | Import under a limit | `ui/tk/parts/limits.tcl`, test | a large hostile CSV stops at the limit with a message |
| 43 | core | 90 | The price sheet | `core/prices.tcl`, test, `tests/data/prices.json` | a loopback server in the test |
| 44 | ergo | 90 | The Tk UI test runner | `tests/tk/run.tcl`, `tools/test.sh` | `tools/test.sh` runs both layouts |
| 45 | ergo | 60 | Screenshots | `tools/shots.tcl` | the PNGs (not in git) look right to a person |
| 46 | ergo | 30 | The icon at build time | `tools/icon.tcl` | a PNG of 1024 x 1024 pixels |
| 47 | ergo | 60 | The bundles | `tools/bundle.sh` | Linux: Linux, Android, wasm; M: macOS and iOS Simulator; W: Windows |
| 48 | ergo | 60 | CI | `.github/workflows/ci.yml` | green on a PR |
| 49 | ergo | 45 | The docs site frame | `site.fm`, `docs/README.md`, `install.md`, `try.md`, `.github/workflows/docs.yml` | `flight-manual build -strict` |
| 50 | ergo | 60 | The API map | `tools/apimap.tcl`, `tools/api-areas.txt` | `tools/apimap.tcl --check` |
| 51 | ergo | 120 | The tutorial, steps 1 to 4 | `docs/tutorial/01..04` | each command of each step runs |
| 52 | ergo | 120 | The tutorial, steps 5 to 8 | `docs/tutorial/05..08` | each command of each step runs |
| 53 | core | 120 | The seam, switching, and native guides | `docs/guides/seam.md`, `switching.md`, `native.md` | build; a person reads them |
| 54 | ergo | 60 | The sandbox, animation, and testing guides | `docs/guides/sandbox.md`, `animation.md`, `testing.md` | build |
| 55 | ergo | 90 | The platform pages | `docs/platforms/*.md` | W and M: a person runs each command of their page |
| 56 | ergo | 45 | The data and file references | `docs/reference/data.md`, `files.md` | build |
| 57 | ergo | 60 | The release | `.github/workflows/release.yml`, `docs/dev/release-checks.md` | a tag on a fork makes the assets |
| 58 | ergo | 60 | Hand check on Windows | none | W: the lines of `release-checks.md` |
| 59 | ergo | 90 | Hand check on the Mac | none | M: macOS, the Simulator, an iPhone |
| 60 | ergo | 60 | Hand check on Android | none | A: an emulator or a phone |

Total: 60 tickets, 4,335 minutes (about 72 hours). Core: 20 tickets, 1,740 minutes. Ergo: 40 tickets, 2,595 minutes. Tickets that need a machine: W 27, 47, 55, 58; M 23, 27, 32-39, 41, 47, 55, 59; A 32-39, 60.

The gap issues of section 11 are apart from this total.

## 13. Decisions of the owner (2026-12-03)

| Id | Decision |
|---|---|
| D1 | The repo is `beetlebugorg/ztk-cards`. The program is `cardbox`. |
| D2 | MIT. |
| D3 | Native views on iOS and Android in version 1. Tk on the desktop and the web. |
| D4 | The price sheet is in version 1. It is off until the user types a URL. The tests use loopback. |
| D5 | One project with a `main.tcl` that starts the CLI or the GUI, until ztcl#1373 closes. |
| D6 | CI builds the iOS and Android apps. The runs on a Simulator, an emulator, and phones are hand checks at each release. |
| D7 | No signed store build in version 1. |
| D8 | Spanish is the second language. |
