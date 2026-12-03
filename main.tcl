# main.tcl: the GUI when Tk is present, else the CLI.
# One project, two programs (docs/dev/spec.md, section 6.6).
# SPDX-License-Identifier: MIT
if {[info commands tk] ne ""} {
    source [file join [file dirname [info script]] ui app.tcl]
    cardbox::ui::start $argv
} else {
    source [file join [file dirname [info script]] cli cli.tcl]
    exit [cardbox::cli::main $argv]
}