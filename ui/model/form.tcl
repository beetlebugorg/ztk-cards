# What this shows: the add and edit form of a card: fields, kinds, choices, checks, and save.
# APIs: Tcl core only: dict, llength, namespace. No Tk, no clock, no file, no random.
# Platforms: each. A caller gives the time and the seed of a new id.
# SPDX-License-Identifier: MIT

# The form spec of Cardbox (docs/dev/spec.md, sections 4, 6.1, 6.9, and 12).
#
# This file needs core/model.tcl and core/grade.tcl. Load them before it, in
# this order, as the tests of tests/model/ do:
#
#     source core/model.tcl
#     source core/grade.tcl
#     source ui/model/form.tcl
#
# A form state is a card dict. It can hold a bad value while the user types.
# `spec` gives the fields, their kinds, and their choices. `check` gives the
# error of one field, and `save` validates the whole state.
#
# A save result is a dict with `ok`, `card`, and `errors`. On success `ok`
# is 1, `card` is the full card, and `errors` is empty. On failure `ok` is
# 0, `card` is empty, and `errors` has the error dicts of core/model.tcl.
# A new card gets its id from the time and the seed that the caller gives
# to `save`; an edited card keeps its id.

namespace eval cardbox::form {
    # The kinds of the form. A text field is one line, and a multiline
    # field keeps its lines. A choice field has one of the `choices` values,
    # and a check field is a boolean.
    variable kinds {text multiline choice check}

    # The fields of the form, in the order of section 4.
    variable field_names [list player team year set number grade corners edges \
        surface centering gradedBy value want notes]

    # The fields whose value is one of the 19 grades of section 6.9.
    variable choice_fields {grade corners edges surface centering}

    # The fields that core/model.tcl requires.
    variable required_fields {player set number}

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

    namespace export spec fields field kinds choices check errors new \
        with_field suggest save
}

# cardbox::form::spec
#
# Returns the field specs, in the order of the form. Each spec is a dict
# with `name`, `label`, `kind`, `required`, and `choices`. The `choices` of
# a field that is not a choice field is empty.
proc cardbox::form::spec {} {
    set out {}
    foreach name [fields] {
        lappend out [field $name]
    }
    return $out
}

# cardbox::form::fields
#
# Returns the names of the fields of the form, in their order.
proc cardbox::form::fields {} {
    variable field_names
    return $field_names
}

# cardbox::form::field name
#
# Returns the spec of one field. An unknown name is a program error.
proc cardbox::form::field {name} {
    variable labels
    variable required_fields
    if {$name ni [fields]} {
        error "cardbox::form::field: unknown field \"$name\""
    }
    set kind text
    if {$name eq "notes"} {
        set kind multiline
    } elseif {$name eq "want"} {
        set kind check
    } elseif {$name in [ChoiceFields]} {
        set kind choice
    }
    return [dict create \
        name $name \
        label [dict get $labels $name] \
        kind $kind \
        required [expr {$name in $required_fields}] \
        choices [choices $name]]
}

# cardbox::form::kinds
#
# Returns the kinds that a field spec can have.
proc cardbox::form::kinds {} {
    variable kinds
    return $kinds
}

# cardbox::form::choices name
#
# Returns the choices of a choice field: 19 dicts with `value` and `label`,
# from grade 1 to grade 10 in half steps. The empty value, which means no
# grade, is not a choice. A field of another kind has no choices. An
# unknown field is a program error.
proc cardbox::form::choices {name} {
    if {$name ni [fields]} {
        error "cardbox::form::choices: unknown field \"$name\""
    }
    if {$name ni [ChoiceFields]} {
        return {}
    }
    set out {}
    foreach grade [cardbox::grade::grades] {
        lappend out [dict create value $grade \
            label [cardbox::grade::label $grade]]
    }
    return $out
}

# cardbox::form::new ?card?
#
# Returns the state of a form. Without a card it is the empty card. With a
# card it is the normalized card, so an edit form starts with the stored
# values.
proc cardbox::form::new {{card {}}} {
    if {[llength $card] == 0} {
        return [cardbox::model::defaults]
    }
    return [cardbox::model::normalize $card]
}

# cardbox::form::with_field state name value
#
# Returns the state with one field changed. It does not validate the value,
# so the form can hold it while the user types. An unknown field is a
# program error.
proc cardbox::form::with_field {state name value} {
    if {$name ni [fields]} {
        error "cardbox::form::with_field: unknown field \"$name\""
    }
    dict set state $name $value
    return $state
}

# cardbox::form::check name value
#
# Returns the error dict of one field, or an empty string when the value is
# valid. The other fields have their defaults, so the check of a required
# field sees only its own value. An unknown field is a program error.
proc cardbox::form::check {name value} {
    if {$name ni [fields]} {
        error "cardbox::form::check: unknown field \"$name\""
    }
    set card [cardbox::model::new]
    dict set card $name $value
    return [ErrorFor [cardbox::model::validate $card] $name]
}

# cardbox::form::errors state
#
# Returns the error dicts of core/model.tcl for the whole state, in the
# order of the fields. An empty list means a valid card.
proc cardbox::form::errors {state} {
    return [cardbox::model::validate $state]
}

# cardbox::form::suggest state
#
# Returns the suggested grade of section 6.9 from the sub-grades, or an
# empty string when a sub-grade is absent or bad. The user can type another
# grade.
proc cardbox::form::suggest {state} {
    if {[catch {cardbox::grade::suggest $state} grade]} {
        return ""
    }
    return $grade
}

# cardbox::form::save state ?time seed?
#
# Validates the state and returns a save result. A new card has no id, so it
# needs the time (seconds as an integer) and the seed that make its id with
# core/model.tcl. An edited card keeps its id and needs no time or seed. A
# bad time or seed is a program error, as in core/model.tcl.
proc cardbox::form::save {state args} {
    if {[llength $args] ni {0 2}} {
        error "cardbox::form::save: give the state, then the time and the seed"
    }
    set card [cardbox::model::normalize $state]
    set errors [cardbox::model::validate $card]
    if {[llength $errors] > 0} {
        return [dict create ok 0 card {} errors $errors]
    }
    if {[dict get $card id] eq ""} {
        if {[llength $args] != 2} {
            error "cardbox::form::save: a new card needs the time and the seed"
        }
        lassign $args time seed
        dict set card id [cardbox::model::new_id $time $seed]
    }
    return [dict create ok 1 card $card errors {}]
}

# --- private helpers -------------------------------------------------------

# Returns the choice fields, in the order of the form.
proc cardbox::form::ChoiceFields {} {
    variable choice_fields
    return $choice_fields
}

# Returns the first error of a field, or an empty string.
proc cardbox::form::ErrorFor {errors name} {
    foreach error $errors {
        if {[dict get $error field] eq $name} {
            return $error
        }
    }
    return ""
}