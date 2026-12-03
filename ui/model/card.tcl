# What this shows: the detail of one card: the title, the rows, the badge,
#   the art seed, the photos, and the actions.
# APIs: Tcl core only: dict, list, string, regexp, expr. No Tk, no native
#   call, no clock, no file, and no random.
# Platforms: each. A renderer draws the result; a caller gives the card.
# SPDX-License-Identifier: MIT

# The card view model of Cardbox (docs/dev/spec.md, sections 4, 6.1, 6.2,
# 6.9, and 12). The card view (the canvas art, the flip, the shine, and
# the badge) is Tk only, but the data that it draws comes from here.
#
# This file needs core/model.tcl, core/grade.tcl, core/value.tcl, and
# ui/model/session.tcl. Load them before it, in this order, as the tests of
# tests/model/ do:
#
#     source core/model.tcl
#     source core/grade.tcl
#     source core/value.tcl
#     source ui/model/session.tcl
#     source ui/model/card.tcl
#
# A card can be partial: the procs normalize it first, so an empty card
# gives empty text and a card with a bad grade shows that grade with no
# label. `rows` gives the fields of the detail in the order of the form,
# each as a dict with `field`, `label`, `kind`, and `value`. `badge` gives
# the grade, its label, and whether the badge shows. `art` gives the seed
# of the drawing and the photo of one side. `line` is the one line that
# "Copy a card as text" copies. `actions` gives the actions of the screen,
# and `show_set` gives the navigation intent of the session.

namespace eval cardbox::card {
    # The two sides of a card. The front is the first side.
    variable sides {front back}

    # The rows of the detail, in the order of the form of section 4.
    variable row_fields {player team year set number grade corners edges surface centering gradedBy value want notes}

    # The labels of the rows, as in the form of section 4.
    variable labels {
        player    Player
        team      Team
        year      Year
        set       Set
        number    Number
        grade     Grade
        corners   Corners
        edges     Edges
        surface   Surface
        centering Centering
        gradedBy  {Graded by}
        value     Value
        want      Want
        notes     Notes
    }

    # The fields that use the grade scale of section 6.9.
    variable grade_fields {grade corners edges surface centering}

    namespace export sides title subtitle line badge rows field art photos \
        flip actions show_set
}

# cardbox::card::sides
#
# Returns the two sides of a card, front first.
proc cardbox::card::sides {} {
    variable sides
    return $sides
}

# cardbox::card::title card
#
# Returns the title of the detail: the player.
proc cardbox::card::title {card} {
    return [dict get [cardbox::model::normalize $card] player]
}

# cardbox::card::subtitle card
#
# Returns the team and the year on one line, with the empty parts left
# out. Two parts have " · " between them.
proc cardbox::card::subtitle {card} {
    set card [cardbox::model::normalize $card]
    set parts [list]
    foreach field {team year} {
        set value [dict get $card $field]
        if {$value ne ""} {
            lappend parts $value
        }
    }
    return [join $parts " · "]
}

# cardbox::card::line card
#
# Returns one line about the card for "Copy a card as text". The parts are
# the player, the team, the year, the set and number, and the grade with
# its label. Empty parts are left out, and " · " separates the parts.
proc cardbox::card::line {card} {
    set card [cardbox::model::normalize $card]
    set parts [list]
    foreach field {player team year} {
        set value [dict get $card $field]
        if {$value ne ""} {
            lappend parts $value
        }
    }
    set set_name [dict get $card set]
    set number [dict get $card number]
    if {$set_name ne "" && $number ne ""} {
        lappend parts "$set_name #$number"
    } elseif {$set_name ne ""} {
        lappend parts $set_name
    } elseif {$number ne ""} {
        lappend parts "#$number"
    }
    set grade [GradeText [dict get $card grade]]
    if {$grade ne ""} {
        set label [GradeLabel $grade]
        if {$label ne ""} {
            lappend parts "$grade ($label)"
        } else {
            lappend parts $grade
        }
    }
    return [join $parts " · "]
}

# cardbox::card::badge card
#
# Returns a dict with `grade`, `label`, `text`, and `visible`. `text` is
# the grade as the badge draws it, `label` is the label of section 6.9, and
# `visible` is 1 when the card has a grade. A bad grade stays as it is and
# has no label.
proc cardbox::card::badge {card} {
    set card [cardbox::model::normalize $card]
    set grade [GradeText [dict get $card grade]]
    return [dict create \
        grade $grade \
        label [GradeLabel $grade] \
        text $grade \
        visible [expr {$grade ne ""}]]
}

# cardbox::card::rows card
#
# Returns the rows of the detail, in the order of the form. Each row is a
# dict with `field`, `label`, `kind`, and `value`. The kind is text,
# multiline, choice, or check, as in the form spec. A value of money has
# two decimals. A bad value stays as it is, so the renderer can show it.
proc cardbox::card::rows {card} {
    set card [cardbox::model::normalize $card]
    set out [list]
    foreach field [RowFields] {
        lappend out [Row $card $field]
    }
    return $out
}

# cardbox::card::field card name
#
# Returns the row of one field. An unknown field is a program error.
proc cardbox::card::field {card name} {
    if {$name ni [RowFields]} {
        error "cardbox::card::field: unknown field \"$name\""
    }
    return [Row [cardbox::model::normalize $card] $name]
}

# cardbox::card::art card ?side?
#
# Returns a dict with the data of the drawing of one side: `seed`, `side`,
# `photo`, and `hasPhoto`. The seed is the id of the card, and the photo is
# the file name of that side, or the empty string. The default side is the
# front.
proc cardbox::card::art {card {side front}} {
    CheckSide $side
    set card [cardbox::model::normalize $card]
    set photo [dict get $card "photo[string totitle $side]"]
    return [dict create \
        seed [dict get $card id] \
        side $side \
        photo $photo \
        hasPhoto [expr {$photo ne ""}]]
}

# cardbox::card::photos card
#
# Returns a dict with the file names of the front and back photos. An
# empty name means that the card has no photo on that side.
proc cardbox::card::photos {card} {
    set card [cardbox::model::normalize $card]
    return [dict create \
        front [dict get $card photoFront] \
        back [dict get $card photoBack]]
}

# cardbox::card::flip side
#
# Returns the other side. A flip is an involution: two flips give the side
# that they started with.
proc cardbox::card::flip {side} {
    CheckSide $side
    if {$side eq "front"} {
        return back
    }
    return front
}

# cardbox::card::actions card
#
# Returns the actions of the detail screen. Each action is a dict with
# `name` and `label`. The want action has `checked`; the copy action has
# the `text` of `line`; the show-set action has the `intent` of the
# session. A card with no set has no show-set action.
proc cardbox::card::actions {card} {
    set card [cardbox::model::normalize $card]
    set out [list \
        [dict create name edit label Edit] \
        [dict create name want label Want \
            checked [expr {[WantValue $card] eq "1"}]] \
        [dict create name copy label Copy text [line $card]]]
    if {[dict get $card set] ne ""} {
        lappend out [dict create \
            name show-set \
            label "Show set" \
            intent [show_set $card]]
    }
    return $out
}

# cardbox::card::show_set card
#
# Returns the navigation intent that shows the set of the card. A card
# with no set is a program error.
proc cardbox::card::show_set {card} {
    set set_name [dict get [cardbox::model::normalize $card] set]
    if {$set_name eq ""} {
        error "cardbox::card::show_set: the card has no set"
    }
    return [cardbox::session::show_set $set_name]
}

# --- private helpers -------------------------------------------------------

# Returns the rows of the detail, in their order.
proc cardbox::card::RowFields {} {
    variable row_fields
    return $row_fields
}

# Returns the row of one field of a normalized card.
proc cardbox::card::Row {card field} {
    variable labels
    variable grade_fields
    if {$field in $grade_fields} {
        set kind choice
        set value [GradeText [dict get $card $field]]
    } elseif {$field eq "want"} {
        set kind check
        set value [WantValue $card]
    } elseif {$field eq "notes"} {
        set kind multiline
        set value [dict get $card $field]
    } elseif {$field eq "value"} {
        set kind text
        set value [DisplayValue $card]
    } else {
        set kind text
        set value [dict get $card $field]
    }
    return [dict create \
        field $field \
        label [dict get $labels $field] \
        kind $kind \
        value $value]
}

# Returns the canonical form of a grade, or the text as it is when it is
# not on the scale of section 6.9.
proc cardbox::card::GradeText {grade} {
    if {$grade eq ""} {
        return ""
    }
    if {[cardbox::grade::valid? $grade]} {
        return [cardbox::grade::normalize $grade]
    }
    return $grade
}

# Returns the label of a grade, or the empty string for no grade or a bad
# grade.
proc cardbox::card::GradeLabel {grade} {
    if {$grade eq "" || ![cardbox::grade::valid? $grade]} {
        return ""
    }
    return [cardbox::grade::label $grade]
}

# Returns the value of a card with two decimals. A bad value stays as it
# is, so the detail can show it.
proc cardbox::card::DisplayValue {card} {
    set value [dict get $card value]
    if {$value eq ""} {
        return ""
    }
    if {![regexp {^[0-9]+([.][0-9]+)?$} $value]} {
        return $value
    }
    return [cardbox::value::card_value $card]
}

# Returns the want mark as 1 or 0, or the value as it is when it is not a
# boolean.
proc cardbox::card::WantValue {card} {
    set want [dict get $card want]
    if {[string is boolean -strict $want]} {
        return [expr {$want ? 1 : 0}]
    }
    return $want
}

# Checks the name of a side.
proc cardbox::card::CheckSide {side} {
    if {$side ni {front back}} {
        error "cardbox::card: the side must be front or back"
    }
    return $side
}