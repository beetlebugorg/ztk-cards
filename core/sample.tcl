# What this shows: the sample collection, built from the files of data/.
# APIs: Tcl core only: dict, list, string, regexp, return -code error. No Tk, no clock,
#   no file, no random.
# Platforms: each. A caller sources data/words.tcl, parses data/sample.json,
#   and gives the word lists and the parsed data here.
# SPDX-License-Identifier: MIT

# The sample data of Cardbox (docs/dev/spec.md, sections 2, 6.3, and 12).
#
# This file needs core/model.tcl, which a caller loads first:
#   source core/model.tcl
#   source core/sample.tcl
# The caller sources data/words.tcl and parses data/sample.json with
# ztcl::json, then calls `build` with the word dict and the parsed data.
# This file reads no file and calls no host command.
#
# The word dict has the lists `first`, `last`, `town`, and `mascot`. The
# sample data has `sets`, each with `name` and `size`, and `cards`, each
# with fields of the card model. `build` returns a dict with `sets` and
# `cards`; each card is a full, valid model record. `name_problems` is the
# name test: it reports each sample name that the word lists do not make.

namespace eval cardbox::sample {
    namespace export build name_problems
}

# cardbox::sample::build words data
#
# Returns the sample collection: a dict with `sets` and `cards`. `words` is
# the dict of data/words.tcl, and `data` is the parsed data/sample.json.
# A set has `name` and `size`. A card is normalized and valid, and its set
# is one of the sets. A name that the word lists do not make is an error.
proc cardbox::sample::build {words data} {
    CheckWords $words
    if {![dict exists $data sets] || ![dict exists $data cards]} {
        return -code error -errorcode {CARDBOX SAMPLE} \
            "cardbox::sample::build: the sample data must have sets and cards"
    }
    set problems [name_problems $words $data]
    if {[llength $problems] > 0} {
        return -code error -errorcode {CARDBOX SAMPLE} \
            "cardbox::sample::build: [dict get [lindex $problems 0] message]"
    }

    set sets {}
    set set_names {}
    foreach set_data [dict get $data sets] {
        if {![dict exists $set_data name] || ![dict exists $set_data size]} {
            return -code error -errorcode {CARDBOX SAMPLE} \
                "cardbox::sample::build: a set must have a name and a size"
        }
        set name [dict get $set_data name]
        set size [dict get $set_data size]
        if {![string is integer -strict $size] || $size < 1} {
            return -code error -errorcode {CARDBOX SAMPLE} \
                "cardbox::sample::build: the size of set \"$name\" must be a positive integer"
        }
        if {$name in $set_names} {
            return -code error -errorcode {CARDBOX SAMPLE} \
                "cardbox::sample::build: set \"$name\" occurs twice"
        }
        lappend set_names $name
        lappend sets [dict create name $name size $size]
    }

    set cards {}
    foreach card_data [dict get $data cards] {
        set card [cardbox::model::normalize $card_data]
        set errors [cardbox::model::validate $card]
        if {[llength $errors] > 0} {
            return -code error -errorcode {CARDBOX SAMPLE} \
                "cardbox::sample::build: [dict get [lindex $errors 0] message]"
        }
        set set_name [dict get $card set]
        if {$set_name ni $set_names} {
            return -code error -errorcode {CARDBOX SAMPLE} \
                "cardbox::sample::build: the set \"$set_name\" of a card is not in the sets"
        }
        lappend cards $card
    }
    return [dict create sets $sets cards $cards]
}

# cardbox::sample::name_problems words data
#
# Returns a list of the sample names that the word lists do not make. Each
# problem is a dict with `kind` (player, team, or set), `name`, and
# `message`. An empty list means that each name comes from the lists. An
# empty team is allowed: the model makes the team optional.
proc cardbox::sample::name_problems {words data} {
    CheckWords $words
    set problems {}
    if {[dict exists $data sets]} {
        foreach set_data [dict get $data sets] {
            set name [Field $set_data name]
            if {![SetNameOK $words $name]} {
                lappend problems [dict create kind set name $name \
                    message "the set name \"$name\" is not a mascot and a year of the word lists"]
            }
        }
    }
    if {[dict exists $data cards]} {
        foreach card [dict get $data cards] {
            set player [Field $card player]
            if {![PlayerNameOK $words $player]} {
                lappend problems [dict create kind player name $player \
                    message "the player \"$player\" is not a first name and a last name of the word lists"]
            }
            set team [Field $card team]
            if {$team ne "" && ![TeamNameOK $words $team]} {
                lappend problems [dict create kind team name $team \
                    message "the team \"$team\" is not a town and a mascot of the word lists"]
            }
            set set_name [Field $card set]
            if {![SetNameOK $words $set_name]} {
                lappend problems [dict create kind set name $set_name \
                    message "the set name \"$set_name\" is not a mascot and a year of the word lists"]
            }
        }
    }
    return $problems
}

# --- private helpers -------------------------------------------------------

# The value of a field, or the empty string when the field is absent.
proc cardbox::sample::Field {record field} {
    if {[dict exists $record $field]} {
        return [dict get $record $field]
    }
    return ""
}

# The word dict must have four non-empty lists of one-word entries.
proc cardbox::sample::CheckWords {words} {
    foreach kind {first last town mascot} {
        if {![dict exists $words $kind]} {
            return -code error -errorcode {CARDBOX SAMPLE} \
                "cardbox::sample: the word lists have no \"$kind\" list"
        }
        set entries [dict get $words $kind]
        if {[llength $entries] == 0} {
            return -code error -errorcode {CARDBOX SAMPLE} \
                "cardbox::sample: the \"$kind\" word list is empty"
        }
        foreach entry $entries {
            if {[llength $entry] != 1} {
                return -code error -errorcode {CARDBOX SAMPLE} \
                    "cardbox::sample: the \"$kind\" word list entry \"$entry\" is not one word"
            }
        }
    }
}

# The two words of a name, or an empty list when it does not have exactly
# two non-empty words. All words of data/words.tcl are one word.
proc cardbox::sample::TwoWords {name} {
    set parts [split $name " "]
    if {[llength $parts] != 2} {
        return {}
    }
    if {[lindex $parts 0] eq "" || [lindex $parts 1] eq ""} {
        return {}
    }
    return $parts
}

# True for a first name and a last name of the word lists.
proc cardbox::sample::PlayerNameOK {words name} {
    set parts [TwoWords $name]
    if {[llength $parts] == 0} {
        return 0
    }
    lassign $parts first last
    return [expr {$first in [dict get $words first]
        && $last in [dict get $words last]}]
}

# True for a town and a mascot of the word lists.
proc cardbox::sample::TeamNameOK {words name} {
    set parts [TwoWords $name]
    if {[llength $parts] == 0} {
        return 0
    }
    lassign $parts town mascot
    return [expr {$town in [dict get $words town]
        && $mascot in [dict get $words mascot]}]
}

# True for a mascot of the word lists and a four-digit year.
proc cardbox::sample::SetNameOK {words name} {
    set parts [TwoWords $name]
    if {[llength $parts] == 0} {
        return 0
    }
    lassign $parts mascot year
    return [expr {$mascot in [dict get $words mascot]
        && [regexp {^[0-9]{4}$} $year]}]
}