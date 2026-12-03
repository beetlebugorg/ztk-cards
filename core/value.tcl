# What this shows: the value of a card by grade, and the totals of a collection.
# APIs: Tcl core only: dict, expr, string. No Tk, no clock, no file, no random.
# Platforms: each. A caller gives the cards and the base value.
# SPDX-License-Identifier: MIT

# The value rule of Cardbox (docs/dev/spec.md, sections 4, 6.2, 6.9, 12).
#
# A card value is the base value times the factor of the grade. The base
# value comes from the caller (the price sheet of item 43 will give it);
# a value in the card record is a value by hand and wins. This file has
# no host access: the caller gives the cards and the base values.
#
# A value is money. The procs add whole cents, so a total has no error of
# binary fractions, and each value that they return has two decimals:
# "800.00". This file needs core/grade.tcl for the form of a grade.

namespace eval cardbox::value {
    # The factor of each grade, in half steps from 1 to 10. The table is
    # invented for the sample, as section 6.9 says. An empty grade has
    # factor 1, so a card with no grade keeps its base value.
    variable factors {
        1    0.2
        1.5  0.25
        2    0.3
        2.5  0.4
        3    0.5
        3.5  0.6
        4    0.75
        4.5  0.9
        5    1
        5.5  1.2
        6    1.5
        6.5  1.8
        7    2
        7.5  2.5
        8    3
        8.5  4
        9    5
        9.5  6.5
        10   8
    }

    namespace export factors factor estimate card_value total by_set set_total
}

# Returns the factor table, for the docs and the tests.
proc cardbox::value::factors {} {
    variable factors
    return $factors
}

# cardbox::value::factor grade
#
# Returns the factor of a grade of section 6.9. An empty grade has factor
# 1. The forms "9" and "9.0" have one factor. A grade out of the scale is
# an error.
proc cardbox::value::factor {grade} {
    variable factors
    set canonical [cardbox::grade::normalize $grade]
    if {$canonical eq ""} {
        return 1
    }
    return [dict get $factors $canonical]
}

# cardbox::value::estimate base grade
#
# Returns the value of a card with no value by hand: the base value times
# the factor of the grade. A base value is a non-negative number.
proc cardbox::value::estimate {base grade} {
    return [Money [EstimateCents $base $grade]]
}

# cardbox::value::card_value card ?base?
#
# Returns the value of a card. A value by hand in the card wins. Without
# one, the base value and the grade give the value. The base is a number,
# a dict of base values by card id, or a command prefix that takes the
# card and returns its base value. An empty base is zero.
proc cardbox::value::card_value {card {base ""}} {
    return [Money [CardCents $card $base]]
}

# cardbox::value::total cards ?base?
#
# Returns the total value of a list of cards. A card with a value by hand
# gives that value; each other card uses the base. A plain number in the
# list adds itself, so a caller can total values that it has already.
proc cardbox::value::total {cards {base ""}} {
    set sum 0
    foreach card $cards {
        if {[string is double -strict $card]} {
            incr sum [Cents [CheckNumber $card value]]
        } else {
            incr sum [CardCents $card $base]
        }
    }
    return [Money $sum]
}

# cardbox::value::by_set cards ?base?
#
# Returns a dict of the total value of each set, in the order in which the
# sets first appear in the cards.
proc cardbox::value::by_set {cards {base ""}} {
    set totals [dict create]
    foreach card $cards {
        set set_name [Field $card set ""]
        set sum 0
        if {[dict exists $totals $set_name]} {
            set sum [dict get $totals $set_name]
        }
        dict set totals $set_name [expr {$sum + [CardCents $card $base]}]
    }
    dict for {set_name sum} $totals {
        dict set totals $set_name [Money $sum]
    }
    return $totals
}

# cardbox::value::set_total set_name cards ?base?
#
# Returns the total value of the cards of one set. The set name must match
# exactly.
proc cardbox::value::set_total {set_name cards {base ""}} {
    set sum 0
    foreach card $cards {
        if {[Field $card set ""] eq $set_name} {
            incr sum [CardCents $card $base]
        }
    }
    return [Money $sum]
}

# --- private helpers -------------------------------------------------------

# The value of a card in whole cents: the value by hand, or the estimate.
proc cardbox::value::CardCents {card base} {
    set manual [Field $card value ""]
    if {$manual ne ""} {
        return [Cents [CheckManual $manual]]
    }
    return [EstimateCents [BaseFor $base $card] [Field $card grade ""]]
}

# The base value times the factor of the grade, in whole cents.
proc cardbox::value::EstimateCents {base grade} {
    set factor [factor $grade]
    return [expr {wide(round([Cents [CheckBase $base]] * $factor))}]
}

# A non-negative amount in whole cents. A third decimal rounds.
proc cardbox::value::Cents {amount} {
    return [expr {wide(round($amount * 100.0))}]
}

# The text of an amount of whole cents, with two decimals.
proc cardbox::value::Money {cents} {
    return [format %d.%02d [expr {$cents / 100}] [expr {$cents % 100}]]
}

# The value of a field, or a default when the card does not have it.
proc cardbox::value::Field {card field default} {
    if {[dict exists $card $field]} {
        return [dict get $card $field]
    }
    return $default
}

# A base value or a value by hand is a non-negative number, as in the
# validation of core/model.tcl.
proc cardbox::value::CheckBase {value} {
    return [CheckNumber $value "base value"]
}

proc cardbox::value::CheckManual {value} {
    return [CheckNumber $value "value"]
}

proc cardbox::value::CheckNumber {value label} {
    if {![regexp {^[0-9]+([.][0-9]+)?$} $value]} {
        error "cardbox::value: the $label must be a non-negative number"
    }
    return $value
}

# The base value of one card. The base is a number for every card, a dict
# by card id, or a command prefix that takes the card.
proc cardbox::value::BaseFor {base card} {
    if {$base eq ""} {
        return 0
    }
    if {[regexp {^[0-9]+([.][0-9]+)?$} $base]} {
        return $base
    }
    if {[info commands [lindex $base 0]] ne ""} {
        return [CheckBase [{*}$base $card]]
    }
    if {![catch {dict size $base}]} {
        set id [Field $card id ""]
        if {$id ne "" && [dict exists $base $id]} {
            return [CheckBase [dict get $base $id]]
        }
        return 0
    }
    error "cardbox::value: the base must be a number, a dict by id, or a command"
}
