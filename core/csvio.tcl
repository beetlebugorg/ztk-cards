# What this shows: CSV in and out for the card records.
# APIs: Tcl core only: dict, string, regexp, namespace. No Tk, no clock, no file, no random.
# Platforms: each. A caller gives the text of a channel or of a file.
# SPDX-License-Identifier: MIT

# CSV import and export of Cardbox (docs/dev/spec.md, sections 4, 6.2, 7, 12).
#
# This file needs core/model.tcl, which a caller loads first. It converts
# text and calls no host command: the caller reads and writes the channels.
#
# The first row is a header. Each column names a field of
# `cardbox::model::fields`; the columns can be in any order, and a column
# that is not there gets its default. The three required fields (player,
# set, number) must be columns. A duplicate or unknown column, a row with
# another number of fields than the header, and an invalid card are errors.
#
# The writer uses the field order of `cardbox::model::fields`, writes LF
# between rows, and quotes a field that has a comma, a quote, a line break,
# or space at an end. A quote in a field is doubled.
#
# `parse` returns normalized cards. `serialize` returns CSV text. A bad CSV
# or an invalid card is an error whose message starts with "line N:". Its
# error code is {CARDBOX DATA N}, so a caller can read the line. A field
# longer than `max_field` characters is an error.
#
# A spreadsheet runs a cell that starts with =, +, -, or @ as a formula.
# The export keeps each text exactly as it is, so that an import gives the
# same cards. Open the file as text, or import it as text, in a
# spreadsheet. Test csvio-6.2 checks this rule.

namespace eval cardbox::csvio {
    # The longest field, in characters, that an import takes.
    variable max_field 65536

    namespace export columns parse serialize
}

# Returns the CSV columns, in the order in which `serialize` writes them.
proc cardbox::csvio::columns {} {
    return [cardbox::model::fields]
}

# cardbox::csvio::parse text
#
# Returns the cards of a CSV text. The first row is the header. Each card
# is normalized; the import keeps the id of a row, if it has one. An empty
# text, or a header with no row, gives an empty list.
proc cardbox::csvio::parse {text} {
    set rows [ParseRows $text]
    if {[llength $rows] == 0} {
        return {}
    }

    lassign [lindex $rows 0] header_line header
    set names {}
    set seen [dict create]
    foreach column $header {
        set name [string trim $column]
        if {$name eq ""} {
            DataError $header_line "the header has an empty column name"
        }
        if {$name ni [cardbox::model::fields]} {
            DataError $header_line "unknown column \"$name\""
        }
        if {[dict exists $seen $name]} {
            DataError $header_line "duplicate column \"$name\""
        }
        dict set seen $name 1
        lappend names $name
    }
    foreach name [cardbox::model::required] {
        if {![dict exists $seen $name]} {
            DataError $header_line "the header has no \"$name\" column"
        }
    }

    set cards {}
    foreach row_info [lrange $rows 1 end] {
        lassign $row_info line values
        if {[llength $values] != [llength $names]} {
            DataError $line "[llength $values] fields, but the header has [llength $names]"
        }
        set card [cardbox::model::new]
        foreach name $names value $values {
            CheckLength $line $name $value
            dict set card $name $value
        }
        set card [cardbox::model::normalize $card]
        set errors [cardbox::model::validate $card]
        if {[llength $errors] > 0} {
            DataError $line [ErrorText $errors]
        }
        lappend cards $card
    }
    return $cards
}

# cardbox::csvio::serialize cards
#
# Returns the CSV text of a list of cards: the header, then one row for
# each card. Each card is normalized first. An invalid card is an error
# with its position in the list.
proc cardbox::csvio::serialize {cards} {
    set lines [list [join [columns] ,]]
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
        set values {}
        foreach field [columns] {
            lappend values [Escape [dict get $card $field]]
        }
        lappend lines [join $values ,]
    }
    return [join $lines "\n"]
}

# --- private helpers -------------------------------------------------------

# The error of a data file. The CLI of section 7 prints the line.
proc cardbox::csvio::DataError {line message} {
    return -code error -errorcode [list CARDBOX DATA $line] \
        "line $line: $message"
}

# An error for a field that is longer than max_field.
proc cardbox::csvio::CheckLength {line name value} {
    variable max_field
    if {[string length $value] > $max_field} {
        DataError $line "the field \"$name\" is longer than $max_field characters"
    }
}

# The messages of the validation errors of one record.
proc cardbox::csvio::ErrorText {errors} {
    set parts {}
    foreach problem $errors {
        lappend parts "[dict get $problem field]: [dict get $problem message]"
    }
    return [join $parts {; }]
}

# The CSV field of a value: quotes, line breaks, and end space force a
# quoted field.
proc cardbox::csvio::Escape {value} {
    set quoted [regexp {[",\r\n]} $value]
    if {!$quoted && [regexp {^\s|\s$} $value]} {
        set quoted 1
    }
    if {!$quoted} {
        return $value
    }
    return "\"[string map {\" \"\"} $value]\""
}

# Adds a row unless it is a blank line. A row is {line fields}.
proc cardbox::csvio::AddRow {rows_name row_name line quoted_name} {
    upvar 1 $rows_name rows
    upvar 1 $row_name row
    upvar 1 $quoted_name quoted
    if {[llength $row] == 1 && !$quoted && [string trim [lindex $row 0]] eq ""} {
        return
    }
    lappend rows [list $line $row]
}

# The rows of a CSV text. Each row is {start-line fields}. A quoted field
# can have commas, quotes, and line breaks. CRLF and CR are line breaks.
proc cardbox::csvio::ParseRows {text} {
    set rows {}
    set row {}
    set field ""
    set in_quotes 0
    set after_quote 0
    set quoted 0
    set line 1
    set row_line 1
    set field_line 1
    set i 0
    set length [string length $text]
    if {$length > 0 && [string index $text 0] eq "\ufeff"} {
        set i 1
    }
    while {$i < $length} {
        set char [string index $text $i]
        if {$in_quotes} {
            if {$char eq "\""} {
                if {[string index $text [expr {$i + 1}]] eq "\""} {
                    append field "\""
                    incr i 2
                } else {
                    set in_quotes 0
                    set after_quote 1
                    incr i
                }
                continue
            }
            append field $char
            if {$char eq "\r"} {
                if {[string index $text [expr {$i + 1}]] eq "\n"} {
                    append field "\n"
                    incr i
                }
                incr line
            } elseif {$char eq "\n"} {
                incr line
            }
            incr i
            continue
        }
        if {$after_quote} {
            if {$char eq ","} {
                lappend row $field
                set field ""
                set after_quote 0
                incr i
                continue
            }
            if {$char eq "\r" || $char eq "\n"} {
                lappend row $field
                AddRow rows row $row_line quoted
                set row {}
                set field ""
                set after_quote 0
                set quoted 0
                if {$char eq "\r" && [string index $text [expr {$i + 1}]] eq "\n"} {
                    incr i
                }
                incr i
                incr line
                set row_line $line
                continue
            }
            DataError $line "a character follows a closing quote"
        }
        if {$char eq "\""} {
            if {$field ne ""} {
                DataError $line "a quote is in an unquoted field"
            }
            set in_quotes 1
            set quoted 1
            set field_line $line
            incr i
        } elseif {$char eq ","} {
            lappend row $field
            set field ""
            incr i
        } elseif {$char eq "\r" || $char eq "\n"} {
            lappend row $field
            AddRow rows row $row_line quoted
            set row {}
            set field ""
            set quoted 0
            if {$char eq "\r" && [string index $text [expr {$i + 1}]] eq "\n"} {
                incr i
            }
            incr i
            incr line
            set row_line $line
        } else {
            append field $char
            incr i
        }
    }
    if {$in_quotes} {
        DataError $field_line "a quoted field does not end"
    }
    if {$after_quote || $field ne "" || [llength $row] > 0} {
        lappend row $field
        AddRow rows row $row_line quoted
    }
    return $rows
}