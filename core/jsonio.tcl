# What this shows: JSON in and out for the card records.
# APIs: ztcl::json, and Tcl core: dict, string, namespace. No Tk, no clock, no file, no random.
# Platforms: each. A caller gives the text of a channel or of a file.
# SPDX-License-Identifier: MIT

# JSON import and export of Cardbox (docs/dev/spec.md, sections 4, 6.2, 7, 12).
#
# This file needs core/model.tcl, which a caller loads first, and the
# ztcl::json package, which this file loads with `package require`. It
# converts text and calls no host command: the caller reads and writes the
# channels.
#
# `serialize` writes an array of card objects. Each key is a field of
# `cardbox::model::fields`, in that order. Each value is a JSON string,
# except `want`, which is true or false. A value is a string so that money
# stays exact and a card number keeps a leading zero: no binary float and
# no rounding enters the file.
#
# `parse` takes that array, one card object, or an object with a `cards`
# array, such as the store of section 6.7. A JSON number or a string can
# stand for a text field, and null stands for an empty optional field.
# `want` takes a boolean, a number, or a boolean word of Tcl. Each card is
# normalized. A bad JSON text, a bad card, or an invalid card is an error;
# an error of a card starts with "line N:", and its error code is
# {CARDBOX DATA N}. A key that is not a field of the model is an error: the
# import refuses it and does not drop it. A text longer than `max_field`
# characters is an error.

package require ztcl::json

namespace eval cardbox::jsonio {
    # The longest field, in characters, that an import takes.
    variable max_field 65536

    namespace export parse serialize
}

# cardbox::jsonio::parse text
#
# Returns the cards of a JSON text, in their order. An empty array gives an
# empty list.
proc cardbox::jsonio::parse {text} {
    if {[catch {ztcl::json::parse -typed -null {} $text} typed options]} {
        # The error code of a syntax error is {ZT JSON SYNTAX LINE COLUMN}.
        set code [dict get $options -errorcode]
        set line 1
        if {[lrange $code 0 2] eq {ZT JSON SYNTAX}} {
            set line [lindex $code 3]
        }
        return -code error -errorcode [list CARDBOX DATA $line] \
            "invalid JSON: $typed"
    }
    # The scan for lines recurses. On a deep value it can fail before
    # NodeCard refuses that value, so each card then gets line 1.
    if {[catch {CardLines $text} lines]} {
        set lines {}
    }
    set type [lindex $typed 0]
    set value [lindex $typed 1]

    if {$type eq "array"} {
        set nodes $value
    } elseif {$type eq "object"} {
        lassign [FindMember $value cards] found cards_node
        if {$found} {
            if {$cards_node eq "null" || [lindex $cards_node 0] ne "array"} {
                DataError [FirstLine $lines] "the \"cards\" member must be an array"
            }
            set nodes [lindex $cards_node 1]
        } else {
            # One card object.
            set nodes [list $typed]
        }
    } else {
        DataError [FirstLine $lines] "the JSON must be an array of cards, one card object, or an object with a \"cards\" array"
    }

    set cards {}
    set position 0
    foreach node $nodes {
        set line [lindex $lines $position]
        if {$line eq ""} {
            set line 1
        }
        incr position
        set card [NodeCard $node $line]
        set card [cardbox::model::normalize $card]
        set errors [cardbox::model::validate $card]
        if {[llength $errors] > 0} {
            DataError $line [ErrorText $errors]
        }
        lappend cards $card
    }
    return $cards
}

# cardbox::jsonio::serialize cards ?-pretty?
#
# Returns the JSON text of a list of cards: an array of card objects. Each
# card is normalized first. An invalid card is an error with its position
# in the list. `-pretty` puts one member on each line.
proc cardbox::jsonio::serialize {cards {option {}}} {
    if {$option ni {{} -pretty}} {
        error "cardbox::jsonio::serialize: unknown option \"$option\""
    }
    set objects {}
    set position 0
    foreach card $cards {
        incr position
        set card [cardbox::model::normalize $card]
        set errors [cardbox::model::validate $card]
        if {[llength $errors] > 0} {
            set id [dict get $card id]
            set label "card $position"
            if {$id ne ""} {
                append label " ($id)"
            }
            error "$label: [ErrorText $errors]"
        }
        lappend objects [CardObject $card]
    }
    set json [ztcl::json::array {*}$objects]
    if {$option eq "-pretty"} {
        return [ztcl::json::pretty -indent 2 $json]
    }
    return $json
}

# --- private helpers -------------------------------------------------------

# The error of a data file. The CLI of section 7 prints the line.
proc cardbox::jsonio::DataError {line message} {
    return -code error -errorcode [list CARDBOX DATA $line] \
        "line $line: $message"
}

# The messages of the validation errors of one record.
proc cardbox::jsonio::ErrorText {errors} {
    set parts {}
    foreach problem $errors {
        lappend parts "[dict get $problem field]: [dict get $problem message]"
    }
    return [join $parts {; }]
}

# The first line of a card list, or 1 when there is none.
proc cardbox::jsonio::FirstLine {lines} {
    if {[llength $lines] == 0} {
        return 1
    }
    return [lindex $lines 0]
}

# The JSON object of one normalized card.
proc cardbox::jsonio::CardObject {card} {
    set members {}
    foreach field [cardbox::model::fields] {
        set value [dict get $card $field]
        if {$field eq "want"} {
            lappend members $field [ztcl::json::bool $value]
        } else {
            lappend members $field [ztcl::json::string $value]
        }
    }
    return [ztcl::json::object {*}$members]
}

# Finds a member of a typed object. Returns {found node}.
proc cardbox::jsonio::FindMember {members key} {
    foreach {name node} $members {
        if {$name eq $key} {
            return [list 1 $node]
        }
    }
    return {0 {}}
}

# The card of a typed JSON node. A node is {type value}, or null.
proc cardbox::jsonio::NodeCard {node line} {
    if {$node eq "null" || [lindex $node 0] ne "object"} {
        DataError $line "a card must be an object"
    }
    set card [cardbox::model::new]
    set seen [dict create]
    foreach {key value_node} [lindex $node 1] {
        if {$key ni [cardbox::model::fields]} {
            DataError $line "unknown field \"$key\""
        }
        if {[dict exists $seen $key]} {
            DataError $line "duplicate field \"$key\""
        }
        dict set seen $key 1
        dict set card $key [NodeValue $value_node $key $line]
    }
    return $card
}

# The Tcl value of a typed JSON value for a card field. Only `want` takes a
# boolean, and only a scalar can be a field.
proc cardbox::jsonio::NodeValue {node field line} {
    if {$node eq "null"} {
        return ""
    }
    lassign $node type value
    switch -- $type {
        string - number {
            variable max_field
            if {[string length $value] > $max_field} {
                DataError $line "the field \"$field\" is longer than $max_field characters"
            }
            return $value
        }
        bool {
            if {$field ne "want"} {
                DataError $line "the field \"$field\" must be text, a number, or null"
            }
            return [expr {$value eq "true" ? 1 : 0}]
        }
        default {
            DataError $line "the field \"$field\" must be text, a number, or null"
        }
    }
}

# --- the line of each card -------------------------------------------------
#
# ztcl::json gives the value and the line of a syntax error, but not the
# line of each value. These scanners find the first line of each card of
# the top-level array, or of the `cards` array of a store object. The JSON
# is valid when they run, so they only walk its structure.

# The first line of each card of a JSON text.
proc cardbox::jsonio::CardLines {text} {
    set i 0
    set line 1
    SkipSpace $text i line
    if {$i >= [string length $text]} {
        return {}
    }
    set char [string index $text $i]
    if {$char eq "\["} {
        return [ScanArrayCards $text i line]
    }
    if {$char ne "\{"} {
        return [list $line]
    }
    set object_line $line
    incr i
    SkipSpace $text i line
    if {[string index $text $i] eq "\}"} {
        return [list $object_line]
    }
    while {$i < [string length $text]} {
        SkipSpace $text i line
        set key [ScanString $text i line]
        SkipSpace $text i line
        incr i
        SkipSpace $text i line
        if {$key eq "cards"} {
            if {[string index $text $i] eq "\["} {
                return [ScanArrayCards $text i line]
            }
            return [list $line]
        }
        SkipValue $text i line
        SkipSpace $text i line
        set char [string index $text $i]
        if {$char eq ","} {
            incr i
            continue
        }
        break
    }
    return [list $object_line]
}

# The first line of each element of the array at the index.
proc cardbox::jsonio::ScanArrayCards {text index_name line_name} {
    upvar 1 $index_name i
    upvar 1 $line_name line
    set lines {}
    incr i
    SkipSpace $text i line
    if {[string index $text $i] eq "\]"} {
        incr i
        return {}
    }
    while {$i < [string length $text]} {
        SkipSpace $text i line
        lappend lines $line
        SkipValue $text i line
        SkipSpace $text i line
        set char [string index $text $i]
        if {$char eq ","} {
            incr i
            continue
        }
        if {$char eq "\]"} {
            incr i
        }
        break
    }
    return $lines
}

# Skips white space and counts lines. A BOM at the start is white space.
proc cardbox::jsonio::SkipSpace {text index_name line_name} {
    upvar 1 $index_name i
    upvar 1 $line_name line
    set length [string length $text]
    while {$i < $length} {
        set char [string index $text $i]
        if {$char eq " " || $char eq "\t" || $char eq "\ufeff"} {
            incr i
        } elseif {$char eq "\n"} {
            incr i
            incr line
        } elseif {$char eq "\r"} {
            incr i
            if {[string index $text $i] eq "\n"} {
                incr i
            }
            incr line
        } else {
            return
        }
    }
}

# Reads the JSON string at the index and returns its Tcl value.
proc cardbox::jsonio::ScanString {text index_name line_name} {
    upvar 1 $index_name i
    upvar 1 $line_name line
    set start $i
    set length [string length $text]
    incr i
    while {$i < $length} {
        set char [string index $text $i]
        if {$char eq "\\"} {
            incr i 2
        } elseif {$char eq "\""} {
            incr i
            break
        } else {
            if {$char eq "\n"} {
                incr line
            }
            incr i
        }
    }
    return [ztcl::json::parse -null {} [string range $text $start [expr {$i - 1}]]]
}

# Skips one JSON value at the index.
proc cardbox::jsonio::SkipValue {text index_name line_name} {
    upvar 1 $index_name i
    upvar 1 $line_name line
    set length [string length $text]
    SkipSpace $text i line
    set char [string index $text $i]
    if {$char eq "\""} {
        ScanString $text i line
        return
    }
    if {$char eq "\{"} {
        incr i
        SkipSpace $text i line
        if {[string index $text $i] eq "\}"} {
            incr i
            return
        }
        while {$i < $length} {
            SkipSpace $text i line
            ScanString $text i line
            SkipSpace $text i line
            incr i
            SkipValue $text i line
            SkipSpace $text i line
            set char [string index $text $i]
            if {$char eq ","} {
                incr i
                continue
            }
            if {$char eq "\}"} {
                incr i
            }
            return
        }
        return
    }
    if {$char eq "\["} {
        incr i
        SkipSpace $text i line
        if {[string index $text $i] eq "\]"} {
            incr i
            return
        }
        while {$i < $length} {
            SkipValue $text i line
            SkipSpace $text i line
            set char [string index $text $i]
            if {$char eq ","} {
                incr i
                continue
            }
            if {$char eq "\]"} {
                incr i
            }
            return
        }
        return
    }
    while {$i < $length} {
        set char [string index $text $i]
        if {$char eq "," || $char eq "\]" || $char eq "\}" \
                || $char eq " " || $char eq "\t" || $char eq "\r" || $char eq "\n"} {
            return
        }
        incr i
    }
}