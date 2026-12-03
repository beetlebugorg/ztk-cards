# What this shows: the collection screen: sections, rows, search, and actions.
# APIs: Tcl core only: dict, expr, join, string, switch. No Tk, no native call,
#   no clock, no file, and no random.
# Platforms: each. A renderer draws the rows and applies the actions.
# SPDX-License-Identifier: MIT

# The collection view model of Cardbox (docs/dev/spec.md, sections 4, 6.1, 12).
#
# This file needs core/grade.tcl, core/filter.tcl, and ui/model/session.tcl.
# Load them before it, in this order, as the tests of tests/model/ do:
#
#     source core/grade.tcl
#     source core/filter.tcl
#     source ui/model/session.tcl
#     source ui/model/collection.tcl
#
# A row is a dict with `id`, `text`, `detail`, `symbol`, `accessory`,
# `indent`, `want`, and `actions`. `text` is the player, and `detail` joins
# the year, the set, the number, and the grade with " | ". `symbol` is empty
# because a native list row has no image today (ztk#911). `accessory` is
# "disclosure", because a tap opens the card. The `actions` of a row are the
# swipe actions: want and delete.
#
# A section is a dict with `title` and `rows`. A section holds the cards of
# one set. A card with no set goes in the section "No set". A query filters
# the cards before the sections group them. The sections are in the order
# in which the sets first appear in those cards; a sort key orders the cards
# inside each section only.
#
# An action is a dict with `name`, `label`, and `style`. The want action has
# the name `want` and toggles the mark; the delete action has the name
# `delete` and the style `destructive`. `perform` applies an action to a
# list of cards and returns a new list. It leaves the given list unchanged.

namespace eval cardbox::collection {
    # The sort keys of the collection, in the order of the sort menu.
    variable sort_keys {number year grade value}

    # The title of the section of cards that have no set.
    variable no_set_title {No set}

    namespace export sort_keys rows search sections actions open perform
}

# cardbox::collection::sort_keys
#
# Returns the sort keys of the collection: number, year, grade, and value.
proc cardbox::collection::sort_keys {} {
    variable sort_keys
    return $sort_keys
}

# cardbox::collection::rows cards ?sortKey ?direction??
#
# Returns one row dict for each card, in the order of the cards. A sort key
# of number, year, grade, or value sorts the rows; the direction is `asc`
# (the default) or `desc`. A card with no value for the sort key goes last
# in each direction, as in core/filter.tcl.
proc cardbox::collection::rows {cards {sortKey {}} {direction asc}} {
    return [RowsOf [Ordered $cards $sortKey $direction]]
}

# cardbox::collection::search cards query ?sortKey ?direction??
#
# Returns the row dicts of the cards that match the query, in their order.
# The query is the query language of core/filter.tcl. An empty query matches
# each card. A bad query is an error.
proc cardbox::collection::search {cards query {sortKey {}} {direction asc}} {
    return [RowsOf [cardbox::filter::find $cards $query $sortKey $direction]]
}

# cardbox::collection::sections cards ?query? ?sortKey ?direction??
#
# Returns the sections of the cards that match the query. Each section is a
# dict with `title`, the set name, and `rows`, the row dicts of that set.
# The sections are in the order in which the sets first appear in the cards
# that match. A sort key orders the cards inside each section, and does not
# move a section. A bad query, sort key, or direction is an error.
proc cardbox::collection::sections {cards {query {}} {sortKey {}} {direction asc}} {
    set matches [cardbox::filter::select $cards $query]
    set ordered $matches
    if {$sortKey ne ""} {
        set ordered [cardbox::filter::sort $matches $sortKey $direction]
    }
    # The section order comes from the cards that match, before the sort.
    set titles {}
    foreach card $matches {
        set title [SectionTitle $card]
        if {$title ni $titles} {
            lappend titles $title
        }
    }
    set grouped [dict create]
    foreach card $ordered {
        dict lappend grouped [SectionTitle $card] [Row $card]
    }
    set out {}
    foreach title $titles {
        lappend out [dict create title $title rows [dict get $grouped $title]]
    }
    return $out
}

# cardbox::collection::actions card
#
# Returns the swipe actions of a card: want and delete. The label of the
# want action is "Want" for a card that is not wanted, and "Unwant" for a
# card that is wanted. The delete action has the style `destructive`.
proc cardbox::collection::actions {card} {
    set wanted [WantValue $card]
    return [list \
        [dict create name want \
            label [expr {$wanted ? "Unwant" : "Want"}] \
            style default checked $wanted] \
        [dict create name delete label Delete style destructive]]
}

# cardbox::collection::open id
#
# Returns the navigation intent to open a card, for a renderer to apply to
# the session. The id has the form of core/model.tcl.
proc cardbox::collection::open {id} {
    return [cardbox::session::open_card $id]
}

# cardbox::collection::perform cards id action
#
# Returns the cards after the action. `want` toggles the want mark of the
# card with the id, and `delete` removes that card. An id that is not in the
# cards changes nothing, so a repeated delete is a fixed point. An unknown
# action is an error. The given list stays unchanged.
proc cardbox::collection::perform {cards id action} {
    switch -- $action {
        want {
            set out {}
            foreach card $cards {
                if {[Field $card id] eq $id} {
                    dict set card want [expr {[WantValue $card] ? 0 : 1}]
                }
                lappend out $card
            }
            return $out
        }
        delete {
            set out {}
            foreach card $cards {
                if {[Field $card id] ne $id} {
                    lappend out $card
                }
            }
            return $out
        }
        default {
            error "cardbox::collection::perform: unknown action \"$action\""
        }
    }
}

# --- private helpers -------------------------------------------------------

# The cards in their order, sorted when a sort key is given.
proc cardbox::collection::Ordered {cards sortKey direction} {
    if {$sortKey eq ""} {
        return $cards
    }
    return [cardbox::filter::sort $cards $sortKey $direction]
}

# One row dict for each card.
proc cardbox::collection::RowsOf {cards} {
    set out {}
    foreach card $cards {
        lappend out [Row $card]
    }
    return $out
}

# The row dict of one card.
proc cardbox::collection::Row {card} {
    return [dict create \
        id [Field $card id] \
        text [Field $card player] \
        detail [Detail $card] \
        symbol "" \
        accessory disclosure \
        indent 0 \
        want [WantValue $card] \
        actions [actions $card]]
}

# The detail line of a row: year, set, number, and grade, in that order.
proc cardbox::collection::Detail {card} {
    set parts {}
    set year [Field $card year]
    if {$year ne ""} {
        lappend parts $year
    }
    set set_name [Field $card set]
    if {$set_name ne ""} {
        lappend parts $set_name
    }
    set number [Field $card number]
    if {$number ne ""} {
        lappend parts "#$number"
    }
    set grade [Field $card grade]
    if {$grade ne ""} {
        if {[cardbox::grade::valid? $grade]} {
            set canonical [cardbox::grade::normalize $grade]
            lappend parts [string trim \
                "[cardbox::grade::label $canonical] $canonical"]
        } else {
            lappend parts $grade
        }
    }
    return [join $parts " | "]
}

# The title of the section of a card.
proc cardbox::collection::SectionTitle {card} {
    variable no_set_title
    set set_name [Field $card set]
    if {$set_name eq ""} {
        return $no_set_title
    }
    return $set_name
}

# The want mark of a card as 1 or 0. A bad mark is 0, as in core/filter.tcl.
proc cardbox::collection::WantValue {card} {
    set want [string trim [Field $card want]]
    if {[string is boolean -strict $want]} {
        return [expr {$want ? 1 : 0}]
    }
    return 0
}

# The value of a field, or a default when the card does not have it.
proc cardbox::collection::Field {card field {default {}}} {
    if {[dict exists $card $field]} {
        return [dict get $card $field]
    }
    return $default
}