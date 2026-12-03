# What this shows: the sets, their completion counts, and the want list.
# APIs: Tcl core only: dict, expr, scan, string, regexp, namespace. No Tk, no clock, no file, no random.
# Platforms: each. A caller gives the sets and the cards.
# SPDX-License-Identifier: MIT

# The sets and the want list of Cardbox (docs/dev/spec.md, sections 4 and 12).
#
# A set is a dict with `name` and `size`: the name of the set and the
# number of cards in it, such as "Lanterns 1987" and 24. A card belongs to
# a set when its `set` field is the name. A set is complete when the cards
# have each number from 1 to size. A second copy of a number does not count
# twice, and a number outside 1 to size does not count.
#
# The API:
#   new name size                  a set dict.
#   normalize set                  a full set: the name is trimmed, and a
#                                  size of digits becomes an integer.
#   validate set                   a list of error dicts, in field order.
#   valid? set                     true when `validate` finds no error.
#   names cards                    the distinct non-empty set names, in the
#                                  order in which the cards first have them.
#   members set_name cards         the cards of the set, in their order.
#   progress set cards             a dict with name, size, have, missing, and
#                                  complete (0 or 1). `missing` is a count.
#   overview sets cards            a progress dict for each set, in order.
#   complete? set cards            true when each number is present.
#   missing_numbers set cards      the numbers from 1 to size that no card has.
#   wanted cards                   the cards with a true `want`, in order.
#   want_count cards               the number of wanted cards.
#   set_want card boolean          the card with `want` 0 or 1.
#   toggle_want card               the card with its want mark flipped.
#
# This file needs no other core file. A test loads core/model.tcl first for
# its card records, then this file:
#   source core/model.tcl
#   source core/sets.tcl

namespace eval cardbox::sets {
    # The fields of a set, in the order of the CLI of section 7.
    variable fields {name size}

    # The empty set. A size of 0 is not a valid set, as a set has cards.
    variable defaults {name "" size 0}

    namespace export fields defaults new normalize validate valid? names \
        members progress overview complete? missing_numbers wanted \
        want_count set_want toggle_want
}

# Returns the fields of a set.
proc cardbox::sets::fields {} {
    variable fields
    return $fields
}

# Returns the empty set.
proc cardbox::sets::defaults {} {
    variable defaults
    return $defaults
}

# cardbox::sets::new name size
#
# Returns a set dict. It does not validate; `validate` reports the errors.
proc cardbox::sets::new {name size} {
    return [dict create name $name size $size]
}

# cardbox::sets::normalize set
#
# Returns a full set: the name is trimmed, a size of digits becomes an
# integer, and a missing field gets its default. An invalid size stays as
# it is, so that `validate` can report it. Other fields are dropped.
proc cardbox::sets::normalize {set} {
    variable defaults
    set out $defaults
    foreach field [dict keys $defaults] {
        if {[dict exists $set $field]} {
            dict set out $field [dict get $set $field]
        }
    }
    dict set out name [string trim [dict get $out name]]
    set size [string trim [dict get $out size]]
    if {[regexp {^[0-9]+$} $size]} {
        scan $size %lld size
        dict set out size $size
    } else {
        dict set out size $size
    }
    return $out
}

# cardbox::sets::validate set
#
# Returns a list of error dicts, in the order of the fields. Each error has
# `field`, `code`, and `message`. An empty list means a valid set. The set
# may be partial: missing fields get their defaults first.
proc cardbox::sets::validate {set} {
    set set [normalize $set]
    set errors {}

    set name [dict get $set name]
    if {$name eq ""} {
        lappend errors [dict create field name code required \
            message "The set name is required."]
    } elseif {[HasControl $name]} {
        lappend errors [dict create field name code text \
            message "The set name must be one line of text."]
    }

    set size [dict get $set size]
    if {$size eq ""} {
        lappend errors [dict create field size code required \
            message "The set size is required."]
    } elseif {![regexp {^[0-9]+$} $size] || $size < 1} {
        lappend errors [dict create field size code size \
            message "The set size must be a positive integer."]
    }

    return $errors
}

# cardbox::sets::valid? set -- true when `validate` finds no error.
proc cardbox::sets::valid? {set} {
    return [expr {[llength [validate $set]] == 0}]
}

# cardbox::sets::names cards
#
# Returns the distinct non-empty set names of the cards, in the order in
# which the cards first have them. A name with only spaces is empty.
proc cardbox::sets::names {cards} {
    set seen [dict create]
    set out {}
    foreach card $cards {
        set name [SetName $card]
        if {$name ne "" && ![dict exists $seen $name]} {
            dict set seen $name 1
            lappend out $name
        }
    }
    return $out
}

# cardbox::sets::members set_name cards
#
# Returns the cards whose set name is set_name, in their order. The match
# is exact, after trimming.
proc cardbox::sets::members {set_name cards} {
    set name [string trim $set_name]
    set out {}
    foreach card $cards {
        if {[SetName $card] eq $name} {
            lappend out $card
        }
    }
    return $out
}

# cardbox::sets::progress set cards
#
# Returns a dict with `name`, `size`, `have`, `missing`, and `complete`.
# `have` is the number of the numbers from 1 to size that the cards of the
# set have, `missing` is size - have, and `complete` is 1 when have is size.
# A set with a bad name or size is an error.
proc cardbox::sets::progress {set cards} {
    set set [CheckSet $set]
    set name [dict get $set name]
    set size [dict get $set size]
    set have [dict size [PresentNumbers $name $size $cards]]
    return [dict create \
        name $name \
        size $size \
        have $have \
        missing [expr {$size - $have}] \
        complete [expr {$have == $size}]]
}

# cardbox::sets::overview sets cards
#
# Returns a progress dict for each set, in the order of the sets.
proc cardbox::sets::overview {sets cards} {
    set out {}
    foreach set $sets {
        lappend out [progress $set $cards]
    }
    return $out
}

# cardbox::sets::complete? set cards
#
# True when the cards of the set have each number from 1 to size.
proc cardbox::sets::complete? {set cards} {
    return [dict get [progress $set $cards] complete]
}

# cardbox::sets::missing_numbers set cards
#
# Returns the numbers from 1 to size that no card of the set has, in order.
proc cardbox::sets::missing_numbers {set cards} {
    set set [CheckSet $set]
    set name [dict get $set name]
    set size [dict get $set size]
    set present [PresentNumbers $name $size $cards]
    set out {}
    for {set number 1} {$number <= $size} {incr number} {
        if {![dict exists $present $number]} {
            lappend out $number
        }
    }
    return $out
}

# cardbox::sets::wanted cards
#
# Returns the cards with a true `want`, in their order. A bad `want` is
# false, as in core/filter.tcl.
proc cardbox::sets::wanted {cards} {
    set out {}
    foreach card $cards {
        if {[WantTrue $card]} {
            lappend out $card
        }
    }
    return $out
}

# cardbox::sets::want_count cards
#
# Returns the number of the cards with a true `want`.
proc cardbox::sets::want_count {cards} {
    set count 0
    foreach card $cards {
        if {[WantTrue $card]} {
            incr count
        }
    }
    return $count
}

# cardbox::sets::set_want card boolean
#
# Returns the card with `want` 0 or 1. The boolean can be any form that Tcl
# accepts, such as yes, no, true, false, on, off, 1, or 0.
proc cardbox::sets::set_want {card boolean} {
    set value [string trim $boolean]
    if {![string is boolean -strict $value]} {
        error "cardbox::sets::set_want: the want mark must be a boolean"
    }
    dict set card want [expr {$value ? 1 : 0}]
    return $card
}

# cardbox::sets::toggle_want card
#
# Returns the card with its want mark flipped. A bad or missing `want` is
# false, so the card becomes wanted.
proc cardbox::sets::toggle_want {card} {
    return [set_want $card [expr {![WantTrue $card]}]]
}

# --- private helpers -------------------------------------------------------

# True for text with a control character, such as a newline or a tab.
proc cardbox::sets::HasControl {text} {
    return [regexp {[[:cntrl:]]} $text]
}

# The value of a field, or "" when the card does not have it.
proc cardbox::sets::Field {card field} {
    if {[dict exists $card $field]} {
        return [dict get $card $field]
    }
    return ""
}

# The trimmed set name of a card.
proc cardbox::sets::SetName {card} {
    return [string trim [Field $card set]]
}

# The number of a card as an integer, or "" when it is not digits.
proc cardbox::sets::CardNumber {card} {
    set number [string trim [Field $card number]]
    if {![regexp {^[0-9]+$} $number]} {
        return ""
    }
    scan $number %lld number
    return $number
}

# A set as a full, valid record. A set needs a name and a positive size.
proc cardbox::sets::CheckSet {set} {
    set set [normalize $set]
    if {[dict get $set name] eq ""} {
        error "cardbox::sets: the set name is required"
    }
    set size [dict get $set size]
    if {![regexp {^[0-9]+$} $size] || $size < 1} {
        error "cardbox::sets: the set size must be a positive integer"
    }
    return $set
}

# The set of the numbers from 1 to size that the cards of the set have.
proc cardbox::sets::PresentNumbers {set_name size cards} {
    set present [dict create]
    foreach card [members $set_name $cards] {
        set number [CardNumber $card]
        if {$number ne "" && $number >= 1 && $number <= $size} {
            dict set present $number 1
        }
    }
    return $present
}

# True when `want` of the card is true. A bad `want` is false.
proc cardbox::sets::WantTrue {card} {
    set value [string trim [Field $card want]]
    if {[string is boolean -strict $value]} {
        return [expr {$value ? 1 : 0}]
    }
    return 0
}