# What this shows: the start of the GUI. This is a stub of item 2.
# APIs: Tk, ttk::label.
# Platforms: each with Tk. Item 19 adds the switch rule and the layouts.
# SPDX-License-Identifier: MIT

# A stub of ui/app.tcl for the start of the app (docs/dev/spec.md, 6.2).
# Item 19 replaces it with the session, the switch rule, and the Tk layout.
namespace eval cardbox::ui {
    namespace export start
}

# Starts the GUI. The stub says that it is a stub.
proc cardbox::ui::start {argv} {
    puts "cardbox: ui/app.tcl is a stub (item 2); item 19 adds the GUI."
    ttk::label .start -text "Cardbox: UI stub (item 2)"
    pack .start
}