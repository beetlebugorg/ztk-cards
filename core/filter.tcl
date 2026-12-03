# What this shows: the query language, the filter, and the sort of the cards.
# APIs: Tcl core only: dict, lsort, regexp, scan, string. No Tk, no clock, no file, no random.
# Platforms: each. The caller gives the cards and the query.
# SPDX-License-Identifier: MIT

# The filter model of Cardbox (docs/dev/spec.md, sections 4 and 7).
#
# A query is a list of terms separated by white space.  A term is one of:
#
#   word              text of the player, team, set, or notes, any case;
#   key:value         a field: text fields match a part, number fields match
#                     the number, `want` takes a boolean, `photo` takes
#                     any, none, front, or back;
#   key>=number       a comparison: >=, <=, >, <, =, or !=;
#   want              the card is wanted;
#   photo             the card has a front or a back photo.
#
# All terms must match.  A card with no number in a field matches no
# comparison of that field, not even `!=`.  Quotes group text with spaces:
# `set:"Lanterns 1987"`.
#
# `parse` returns a query for `matches`, `select`, and `find`.  `sort` orders
# by number, year, grade, or value; a card with no value for the key goes
# last in each direction, and the order of equal cards stays as it was.

namespace eval cardbox::filter {
    # The fields that a query can name, by kind.
    variable string_fields {player team set notes gradedBy}
    variable number_fields {year number grade value corners edges surface centering}
    variable flag_fields {want photo}
    # The fields of a bare word, and the keys of `sort`.
    variable text_fields {player team set notes}
    variable sort_fields {number year grade value}

    namespace export parse matches select sort find
}

# cardbox::filter::parse query
#
# Returns a parsed query: a dict with a `clauses` list.  An empty query has
# no clause and matches each card.  A bad field, value, or quote is an error.
proc cardbox::filter::parse {query} {
    set clauses {}
    foreach token [Tokenize $query] {
        lappend clauses [ParseToken $token]
    }
    return [dict create cardbox.filter query-v1 clauses $clauses]
}

# cardbox::filter::matches card query
#
# True when the card matches the query.  `query` is a string or a parsed
# query.
proc cardbox::filter::matches {card query} {
    return [MatchesParsed $card [ParseQuery $query]]
}

# cardbox::filter::select cards query
#
# Returns the cards that match the query, in their order.
proc cardbox::filter::select {cards query} {
    set parsed [ParseQuery $query]
    set out {}
    foreach card $cards {
        if {[MatchesParsed $card $parsed]} {
            lappend out $card
        }
    }
    return $out
}

# cardbox::filter::find cards query ?sortKey ?direction??
#
# Returns the cards that match, sorted by sortKey when it is not empty.
# The direction is `asc` (the default) or `desc`.
proc cardbox::filter::find {cards query {sortKey {}} {direction asc}} {
    set out [select $cards $query]
    if {$sortKey ne ""} {
        set out [sort $out $sortKey $direction]
    }
    return $out
}

# --- parsing ---------------------------------------------------------------

# Splits on white space, outside quotes.  A backslash quotes the next
# character.  Returns the tokens.
proc cardbox::filter::Tokenize {text} {
    set tokens {}
    set token ""
    set in_token 0
    set quoted 0
    set escaped 0
    foreach char [split $text {}] {
        if {$escaped} {
            append token $char
            set in_token 1
            set escaped 0
        } elseif {$char eq "\\"} {
            set escaped 1
            set in_token 1
        } elseif {$quoted} {
            if {$char eq "\""} {
                set quoted 0
            } else {
                append token $char
            }
            set in_token 1
        } elseif {$char eq "\""} {
            set quoted 1
            set in_token 1
        } elseif {[string is space $char]} {
            if {$in_token} {
                lappend tokens $token
                set token ""
                set in_token 0
            }
        } else {
            append token $char
            set in_token 1
        }
    }
    if {$escaped} {
        error "cardbox::filter::parse: the query ends with a backslash"
    }
    if {$quoted} {
        error "cardbox::filter::parse: a quote is not closed"
    }
    if {$in_token} {
        lappend tokens $token
    }
    return $tokens
}

# Returns the clause of one token.
proc cardbox::filter::ParseToken {token} {
    if {[regexp {^([A-Za-z]+)(>=|<=|!=|=|>|<)(.*)$} $token -> key op value]} {
        return [ComparisonClause $key $op $value]
    }
    if {[regexp {^([A-Za-z]+):(.*)$} $token -> key value]} {
        return [ColonClause $key $value]
    }
    switch -- [string tolower $token] {
        want {
            return [dict create kind flag field want value 1]
        }
        photo {
            return [dict create kind flag field photo value any]
        }
        default {
            return [dict create kind text value $token]
        }
    }
}

# Returns the name of the field, or "" when the query has no such field.
proc cardbox::filter::ResolveField {key} {
    variable string_fields
    variable number_fields
    variable flag_fields
    set lower [string tolower $key]
    if {$lower eq "gradedby"} {
        return gradedBy
    }
    if {$lower in $string_fields || $lower in $number_fields || $lower in $flag_fields} {
        return $lower
    }
    return ""
}

# Returns the clause of `key op value`, for a number field.
proc cardbox::filter::ComparisonClause {key op value} {
    variable number_fields
    set field [ResolveField $key]
    if {$field eq ""} {
        error "cardbox::filter::parse: unknown field \"$key\""
    }
    if {$field ni $number_fields} {
        error "cardbox::filter::parse: $field takes : and not $op"
    }
    if {$value eq ""} {
        error "cardbox::filter::parse: $key$op needs a number"
    }
    set number [NumberValue $value]
    if {$number eq ""} {
        error "cardbox::filter::parse: \"$value\" is not a number"
    }
    return [dict create kind number field $field op $op value $number]
}

# Returns the clause of `key:value`.
proc cardbox::filter::ColonClause {key value} {
    variable number_fields
    set field [ResolveField $key]
    if {$field eq ""} {
        error "cardbox::filter::parse: unknown field \"$key\""
    }
    if {$value eq ""} {
        error "cardbox::filter::parse: $key: needs a value"
    }
    if {$field in $number_fields} {
        set number [NumberValue $value]
        if {$number eq ""} {
            error "cardbox::filter::parse: \"$value\" is not a number"
        }
        return [dict create kind number field $field op = value $number]
    }
    if {$field eq "want"} {
        return [dict create kind flag field want value [WantValue $value]]
    }
    if {$field eq "photo"} {
        return [dict create kind flag field photo value [PhotoValue $value]]
    }
    return [dict create kind string field $field op ~ value $value]
}

# Returns 1 or 0 for a boolean word.
proc cardbox::filter::WantValue {value} {
    switch -- [string tolower $value] {
        1 - true - yes - on {
            return 1
        }
        0 - false - no - off {
            return 0
        }
        default {
            error "cardbox::filter::parse: want takes yes or no, not \"$value\""
        }
    }
}

# Returns any, none, front, or back.
proc cardbox::filter::PhotoValue {value} {
    switch -- [string tolower $value] {
        any - 1 - true - yes - on {
            return any
        }
        none - 0 - false - no - off {
            return none
        }
        front {
            return front
        }
        back {
            return back
        }
        default {
            error "cardbox::filter::parse: photo takes any, none, front, or back, not \"$value\""
        }
    }
}

# --- matching --------------------------------------------------------------

# Returns the parsed query, parsing a string first.
proc cardbox::filter::ParseQuery {query} {
    if {[Parsed? $query]} {
        return $query
    }
    return [parse $query]
}

# True for a value that `parse` returned.
proc cardbox::filter::Parsed? {value} {
    if {![string is list -strict $value]} {
        return 0
    }
    if {[llength $value] < 4 || [llength $value] % 2 != 0} {
        return 0
    }
    if {[catch {dict get $value cardbox.filter} marker]} {
        return 0
    }
    if {$marker ne "query-v1"} {
        return 0
    }
    return [dict exists $value clauses]
}

# True when each clause matches the card.
proc cardbox::filter::MatchesParsed {card parsed} {
    foreach clause [dict get $parsed clauses] {
        if {![MatchClause $card $clause]} {
            return 0
        }
    }
    return 1
}

# True when one clause matches the card.
proc cardbox::filter::MatchClause {card clause} {
    switch -- [dict get $clause kind] {
        text {
            return [TextMatch $card [dict get $clause value]]
        }
        string {
            return [StringMatch [Field $card [dict get $clause field]] \
                [dict get $clause value]]
        }
        number {
            return [NumberMatch [Field $card [dict get $clause field]] \
                [dict get $clause op] [dict get $clause value]]
        }
        flag {
            if {[dict get $clause field] eq "want"} {
                return [expr {[WantTrue $card] == [dict get $clause value]}]
            }
            return [HasPhoto $card [dict get $clause value]]
        }
        default {
            error "cardbox::filter: a bad clause"
        }
    }
}

# Returns the field of the card, or "" when the card has no such field.
proc cardbox::filter::Field {card field} {
    if {[dict exists $card $field]} {
        return [dict get $card $field]
    }
    return ""
}

# True when a word is part of the player, team, set, or notes, any case.
proc cardbox::filter::TextMatch {card word} {
    variable text_fields
    foreach field $text_fields {
        if {[StringMatch [Field $card $field] $word]} {
            return 1
        }
    }
    return 0
}

# True when `part` is a part of `text`, without regard to case.
proc cardbox::filter::StringMatch {text part} {
    return [expr {[string first [string tolower $part] [string tolower $text]] >= 0}]
}

# True when the card has a number in the field and it meets the comparison.
# A card with no number in the field matches no comparison.
proc cardbox::filter::NumberMatch {actual op expected} {
    set number [NumberValue $actual]
    if {$number eq ""} {
        return 0
    }
    switch -- $op {
        = {
            return [expr {$number == $expected}]
        }
        != {
            return [expr {$number != $expected}]
        }
        > {
            return [expr {$number > $expected}]
        }
        >= {
            return [expr {$number >= $expected}]
        }
        < {
            return [expr {$number < $expected}]
        }
        <= {
            return [expr {$number <= $expected}]
        }
        default {
            error "cardbox::filter: a bad comparison"
        }
    }
}

# True when `want` of the card is true.  A bad `want` is false.
proc cardbox::filter::WantTrue {card} {
    set value [string trim [Field $card want]]
    if {[string is boolean -strict $value]} {
        return [expr {$value ? 1 : 0}]
    }
    return 0
}

# True when the card has the photo: any, none, front, or back.
proc cardbox::filter::HasPhoto {card which} {
    set front [expr {[string trim [Field $card photoFront]] ne ""}]
    set back [expr {[string trim [Field $card photoBack]] ne ""}]
    switch -- $which {
        any {
            return [expr {$front || $back}]
        }
        none {
            return [expr {!$front && !$back}]
        }
        front {
            return $front
        }
        back {
            return $back
        }
        default {
            error "cardbox::filter: a bad photo clause"
        }
    }
}

# --- sorting ---------------------------------------------------------------

# cardbox::filter::sort cards key ?direction?
#
# Returns the cards in the order of the key: number, year, grade, or value.
# The direction is `asc` (the default) or `desc`.  A card with no number in
# the key goes last in each direction.  The sort is stable.
proc cardbox::filter::sort {cards key {direction asc}} {
    set field [SortField $key]
    set dir [SortDirection $direction]
    set decorated {}
    set index 0
    foreach card $cards {
        lappend decorated [list $index [SortValue $card $field] $card]
        incr index
    }
    set sorted [lsort -command [list CompareForSort $dir] $decorated]
    set out {}
    foreach item $sorted {
        lappend out [lindex $item 2]
    }
    return $out
}

# Returns the field of a sort key.
proc cardbox::filter::SortField {key} {
    variable sort_fields
    set lower [string tolower $key]
    if {$lower in $sort_fields} {
        return $lower
    }
    error "cardbox::filter::sort: unknown sort key \"$key\": use number, year, grade, or value"
}

# Returns 1 for asc and -1 for desc.
proc cardbox::filter::SortDirection {direction} {
    switch -- [string tolower $direction] {
        asc - ascending {
            return 1
        }
        desc - descending {
            return -1
        }
        default {
            error "cardbox::filter::sort: the direction must be asc or desc, not \"$direction\""
        }
    }
}

# The number of the key, or "" when the card has no number there.
proc cardbox::filter::SortValue {card field} {
    return [NumberValue [Field $card $field]]
}

# The comparison of two decorated cards: index, value, card.  A missing
# value goes last in each direction; equal values keep their index order.
proc cardbox::filter::CompareForSort {direction a b} {
    set index_a [lindex $a 0]
    set value_a [lindex $a 1]
    set index_b [lindex $b 0]
    set value_b [lindex $b 1]
    set missing_a [expr {$value_a eq ""}]
    set missing_b [expr {$value_b eq ""}]
    if {$missing_a && $missing_b} {
        return [expr {$index_a - $index_b}]
    }
    if {$missing_a} {
        return 1
    }
    if {$missing_b} {
        return -1
    }
    if {$value_a < $value_b} {
        return [expr {-$direction}]
    }
    if {$value_a > $value_b} {
        return $direction
    }
    return [expr {$index_a - $index_b}]
}

# --- numbers ---------------------------------------------------------------

# The value of a decimal number, or "" when the text is not one.
proc cardbox::filter::NumberValue {text} {
    if {![regexp {^[+-]?([0-9]+([.][0-9]*)?|[.][0-9]+)$} $text]} {
        return ""
    }
    scan $text %f number
    return $number
}