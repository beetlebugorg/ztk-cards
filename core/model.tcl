# What this shows: the card record, its validation, and its ids.
# APIs: Tcl core only: dict, string, regexp, namespace. No Tk, no clock, no file, no random.
# Platforms: each. A caller gives the time and the seed of an id.
# SPDX-License-Identifier: MIT

# The card model of Cardbox (docs/dev/spec.md, sections 4, 6.2, 6.9, 12).
#
# A card is a dict with the fields of `cardbox::model::fields`.  The record
# has no behavior and no host access: a caller gives the time and the seed
# of an id, and the store keeps the dict.  The labels of a grade are item 4
# (core/grade.tcl); this file checks only the range and the step.

namespace eval cardbox::model {
    # The fields of a card, in the order of the form of section 4.
    variable fields {id player team year set number grade corners edges surface centering gradedBy value want notes photoFront photoBack}

    # The fields that a card must have (the CLI of section 7 needs them).
    variable required {player set number}

    # The four sub-grades of section 6.9.
    variable subgrades {corners edges surface centering}

    # The empty card.  An empty grade, sub-grade, year, or value means "none".
    variable defaults {
        id ""
        player ""
        team ""
        year ""
        set ""
        number ""
        grade ""
        corners ""
        edges ""
        surface ""
        centering ""
        gradedBy ""
        value ""
        want 0
        notes ""
        photoFront ""
        photoBack ""
    }

    namespace export fields required subgrades defaults new normalize validate valid? new_id photo_name
}

# Returns the value of a variable of the namespace, for the docs and tests.
proc cardbox::model::fields {} {
    variable fields
    return $fields
}

proc cardbox::model::required {} {
    variable required
    return $required
}

proc cardbox::model::subgrades {} {
    variable subgrades
    return $subgrades
}

proc cardbox::model::defaults {} {
    variable defaults
    return $defaults
}

# cardbox::model::new ?field value ...?
#
# Returns a full card record: the defaults with the given fields.  It does
# not validate; `validate` reports the errors, so a form can hold a bad
# value while the user types.  An unknown field is a program error.
proc cardbox::model::new {args} {
    variable defaults
    variable fields
    if {[llength $args] % 2 != 0} {
        error "cardbox::model::new: the fields and values must come in pairs"
    }
    set card $defaults
    foreach {field value} $args {
        if {$field ni $fields} {
            error "cardbox::model::new: unknown field \"$field\""
        }
        dict set card $field $value
    }
    return $card
}

# cardbox::model::normalize card
#
# Returns a full record: missing fields get their defaults, the text of one
# line is trimmed, a grade or a sub-grade such as "9.0" becomes "9", and a
# boolean `want` becomes 0 or 1.  An invalid `want`
# stays as it is, so that `validate` can report it.  Notes keep their spaces
# and their lines.
proc cardbox::model::normalize {card} {
    variable defaults
    set out $defaults
    foreach field [dict keys $defaults] {
        if {[dict exists $card $field]} {
            dict set out $field [dict get $card $field]
        }
    }
    foreach field {id player team year set number grade corners edges surface centering gradedBy value photoFront photoBack} {
        dict set out $field [string trim [dict get $out $field]]
    }
    # A grade has one canonical form (core/grade.tcl): "9.0" becomes "9".
    foreach field {grade corners edges surface centering} {
        if {[regexp {^(10|[1-9])[.]0$} [dict get $out $field] -> whole]} {
            dict set out $field $whole
        }
    }
    set want [string trim [dict get $out want]]
    if {[string is boolean -strict $want]} {
        dict set out want [expr {$want ? 1 : 0}]
    } else {
        dict set out want $want
    }
    return $out
}

# cardbox::model::validate card
#
# Returns a list of error dicts, in the order of the fields.  Each error has
# `field`, `code`, and `message`.  An empty list means a valid card.  The
# card may be partial: missing fields get their defaults first.
proc cardbox::model::validate {card} {
    variable subgrades
    set card [normalize $card]
    set errors {}

    set id [dict get $card id]
    if {$id ne "" && ![regexp {^[A-Za-z0-9_-]+$} $id]} {
        lappend errors [dict create field id code id \
            message "The id must have only letters, digits, _ and -."]
    }

    set player [dict get $card player]
    if {$player eq ""} {
        lappend errors [dict create field player code required \
            message "The player is required."]
    } elseif {[HasControl $player]} {
        lappend errors [dict create field player code text \
            message "The player must be one line of text."]
    }

    set team [dict get $card team]
    if {$team ne "" && [HasControl $team]} {
        lappend errors [dict create field team code text \
            message "The team must be one line of text."]
    }

    set year [dict get $card year]
    if {$year ne ""} {
        if {![regexp {^[0-9]{4}$} $year]} {
            lappend errors [dict create field year code year_format \
                message "The year must be four digits."]
        } else {
            scan $year %d number_of_year
            if {$number_of_year < 1800 || $number_of_year > 2100} {
                lappend errors [dict create field year code year_range \
                    message "The year must be from 1800 to 2100."]
            }
        }
    }

    set set_name [dict get $card set]
    if {$set_name eq ""} {
        lappend errors [dict create field set code required \
            message "The set is required."]
    } elseif {[HasControl $set_name]} {
        lappend errors [dict create field set code text \
            message "The set must be one line of text."]
    }

    set number [dict get $card number]
    if {$number eq ""} {
        lappend errors [dict create field number code required \
            message "The number is required."]
    } elseif {![regexp {^[0-9]+$} $number]} {
        lappend errors [dict create field number code number \
            message "The number must be a positive integer."]
    } else {
        scan $number %d number_value
        if {$number_value < 1} {
            lappend errors [dict create field number code number \
                message "The number must be a positive integer."]
        }
    }

    set grade [dict get $card grade]
    if {![GradeOK $grade]} {
        lappend errors [dict create field grade code grade \
            message "The grade must be from 1 to 10 in half steps."]
    }
    foreach field $subgrades {
        if {![GradeOK [dict get $card $field]]} {
            lappend errors [dict create field $field code grade \
                message "The [string tolower $field] sub-grade must be from 1 to 10 in half steps."]
        }
    }

    set graded_by [dict get $card gradedBy]
    if {$graded_by ne "" && [HasControl $graded_by]} {
        lappend errors [dict create field gradedBy code text \
            message "The graded-by text must be one line of text."]
    }

    set value [dict get $card value]
    if {$value ne "" && ![regexp {^[0-9]+([.][0-9]+)?$} $value]} {
        lappend errors [dict create field value code value \
            message "The value must be a non-negative number."]
    }

    if {![string is boolean -strict [dict get $card want]]} {
        lappend errors [dict create field want code boolean \
            message "The want mark must be a boolean."]
    }

    if {[HasMultilineControl [dict get $card notes]]} {
        lappend errors [dict create field notes code notes \
            message "The notes have a control character."]
    }

    foreach field {photoFront photoBack} {
        set photo [dict get $card $field]
        if {![PhotoNameOK $photo]} {
            set label [expr {$field eq "photoFront" ? "front" : "back"}]
            lappend errors [dict create field $field code photo \
                message "The $label photo must be a file name, with no folder."]
        }
    }

    return $errors
}

# cardbox::model::valid? card -- true when `validate` finds no error.
proc cardbox::model::valid? {card} {
    return [expr {[llength [validate $card]] == 0}]
}

# cardbox::model::new_id time seed
#
# Returns a deterministic id, such as "c1m4k2x-3v9p1q8".  The caller gives
# the time (seconds, as an integer) and the seed (any non-empty string).  The
# same time and seed give the same id; a different seed gives another id.
# The id is safe as a file name, and the art uses it as its seed.
proc cardbox::model::new_id {time seed} {
    if {![regexp {^(0|[1-9][0-9]*)$} $time]} {
        error "cardbox::model::new_id: the time must be a non-negative integer"
    }
    if {$seed eq ""} {
        error "cardbox::model::new_id: the seed must not be empty"
    }
    scan $time %lld time_value
    return "c[Base36 $time_value]-[Base36 [Hash $time_value $seed]]"
}

# cardbox::model::photo_name id side ?extension?
#
# Returns the file name of a photo of the card, as section 6.8 says:
# "ID-front.EXT" or "ID-back.EXT".  The extension has no dot; without an
# extension the name has no dot either.
proc cardbox::model::photo_name {id side {extension {}}} {
    if {![regexp {^[A-Za-z0-9_-]+$} $id]} {
        error "cardbox::model::photo_name: bad id \"$id\""
    }
    if {$side ni {front back}} {
        error "cardbox::model::photo_name: the side must be front or back"
    }
    if {$extension eq ""} {
        return "$id-$side"
    }
    if {![regexp {^[A-Za-z0-9]+$} $extension]} {
        error "cardbox::model::photo_name: bad extension \"$extension\""
    }
    return "$id-$side.$extension"
}

# --- private helpers -------------------------------------------------------

# True for text with a control character, such as a newline or a tab.
proc cardbox::model::HasControl {text} {
    return [regexp {[\u0000-\u001f\u007f]} $text]
}

# True for text with a control character other than tab and newline.
proc cardbox::model::HasMultilineControl {text} {
    return [regexp {[\u0000-\u0008\u000b\u000c\u000e-\u001f\u007f]} $text]
}

# The range and the step of section 6.9.  The labels are item 4.
proc cardbox::model::GradeOK {value} {
    if {$value eq ""} {
        return 1
    }
    return [regexp {^([1-9]([.][05])?|10([.]0)?)$} $value]
}

# A photo is a file name in the photos folder, not a path.
proc cardbox::model::PhotoNameOK {name} {
    if {$name eq ""} {
        return 1
    }
    if {$name eq "." || $name eq ".."} {
        return 0
    }
    if {[string length $name] > 255} {
        return 0
    }
    return [expr {![regexp {[/\\\u0000-\u001f\u007f]} $name]}]
}

# FNV-1a, kept positive in 63 bits, over the time and the seed.
proc cardbox::model::Hash {time seed} {
    set h 0xcbf29ce484222325
    foreach char [split "$time|$seed" {}] {
        scan $char %c byte
        set h [expr {$h ^ $byte}]
        set h [expr {($h * 0x100000001b3) & 0x7fffffffffffffff}]
    }
    return $h
}

# The base 36 of a non-negative integer, in lower case.
proc cardbox::model::Base36 {number} {
    set digits 0123456789abcdefghijklmnopqrstuvwxyz
    if {$number == 0} {
        return 0
    }
    set out ""
    while {$number > 0} {
        set out [string index $digits [expr {$number % 36}]]$out
        set number [expr {$number / 36}]
    }
    return $out
}