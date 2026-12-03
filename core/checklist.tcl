# What this shows: the PDF checklist of one set.
# APIs: ztcl::pdf. No Tk, no clock, no file, and no random.
# Platforms: each. A caller gives the bytes of a TrueType font, the set
# name, and the cards.
# SPDX-License-Identifier: MIT

# The PDF checklist of Cardbox (docs/dev/spec.md, sections 4 and 12).
#
# This file needs core/model.tcl, loaded before it:
#   source core/model.tcl
#   source core/checklist.tcl
# `package require ztcl::pdf` loads the PDF command.
#
# A page has at most 30 cards, so the page count does not depend on the
# text. The PDF is not compressed: a test can read its text. The caller
# gives the font, because core reads no file.

package require ztcl::pdf

namespace eval cardbox::checklist {
    # US Letter, in points (1/72 inch).
    variable page_width 612
    variable page_height 792
    variable margin 54

    # The rows of one page. The first row has baseline 660, the row
    # height is 20, and 30 rows end at baseline 80.
    variable rows_per_page 30
    variable row_height 20
    variable first_row_y 660

    # The columns: x and width, in points. The checkbox has no text.
    variable columns {
        number {72 34}
        player {110 142}
        team   {256 138}
        year   {398 38}
        grade  {440 42}
        want   {486 72}
    }

    namespace export pdf page_count
}

# cardbox::checklist::page_count card_count
#
# Returns the number of pages of a checklist with card_count cards. A
# checklist has at least one page, even when it has no card.
proc cardbox::checklist::page_count {card_count} {
    variable rows_per_page
    if {![string is integer -strict $card_count] || $card_count < 0} {
        error "cardbox::checklist::page_count: the count must be a non-negative integer"
    }
    set pages [expr {$card_count / $rows_per_page}]
    if {$card_count % $rows_per_page != 0} {
        incr pages
    }
    return [expr {$pages < 1 ? 1 : $pages}]
}

# cardbox::checklist::pdf font_data set_name cards
#
# Returns the bytes of a PDF checklist of the cards of one set. font_data
# is the bytes of a TrueType font. The cards are card dicts; each row has
# a checkbox, the number, the player, the team, the year, the grade, and
# the want mark. The text of a cell is cut to its column.
proc cardbox::checklist::pdf {font_data set_name cards} {
    variable page_width
    variable page_height

    set normalized {}
    foreach card $cards {
        lappend normalized [cardbox::model::normalize $card]
    }
    set total [page_count [llength $normalized]]

    set doc [ztcl::pdf create -compress 0]
    try {
        set font [ztcl::pdf font $doc $font_data]
        for {set index 0} {$index < $total} {incr index} {
            set page [ztcl::pdf page $doc $page_width $page_height]
            DrawPage $doc $page $font $set_name $normalized $index $total
        }
        return [ztcl::pdf bytes $doc]
    } finally {
        ztcl::pdf delete $doc
    }
}

# --- private helpers -------------------------------------------------------

# Draws one page: the title, the column heads, and the rows of the page.
proc cardbox::checklist::DrawPage {doc page font set_name cards index total} {
    variable page_width
    variable page_height
    variable margin
    variable rows_per_page
    variable row_height
    variable first_row_y
    variable columns

    set count [llength $cards]
    if {$set_name eq ""} {
        set title "Checklist"
    } else {
        set title "Checklist: [Clean $set_name]"
    }
    Text $doc $page $font 18 $margin [expr {$page_height - 54}] $title

    set label [expr {$count == 1 ? "card" : "cards"}]
    Text $doc $page $font 10 $margin [expr {$page_height - 76}] \
        "$count $label - page [expr {$index + 1}] of $total"

    set line_y [expr {$page_height - 88}]
    ztcl::pdf line $doc $page $margin $line_y [expr {$page_width - $margin}] $line_y -width 0.5

    set head_y [expr {$page_height - 104}]
    foreach {field heading} {number No. player Player team Team year Year grade Grade want Want} {
        set x [lindex [dict get $columns $field] 0]
        Text $doc $page $font 9 $x $head_y $heading
    }

    set row_line_y [expr {$page_height - 114}]
    ztcl::pdf line $doc $page $margin $row_line_y [expr {$page_width - $margin}] $row_line_y -width 0.5

    set first [expr {$index * $rows_per_page}]
    set last [expr {$first + $rows_per_page - 1}]
    if {$last >= $count} {
        set last [expr {$count - 1}]
    }
    if {$first >= $count} {
        Text $doc $page $font 10 [lindex [dict get $columns number] 0] $first_row_y "No cards."
        return
    }

    set row 0
    foreach card [lrange $cards $first $last] {
        set y [expr {$first_row_y - $row * $row_height}]
        DrawRow $doc $page $font $y $card
        incr row
    }
}

# Draws one card: the checkbox and the text of the cells.
proc cardbox::checklist::DrawRow {doc page font y card} {
    variable margin
    variable columns

    # The checkbox is 10 points square, from two points below the
    # baseline to eight points above it.
    set top [expr {$y + 8}]
    set bottom [expr {$y - 2}]
    set right [expr {$margin + 10}]
    ztcl::pdf line $doc $page $margin $bottom $right $bottom -width 0.6
    ztcl::pdf line $doc $page $right $bottom $right $top -width 0.6
    ztcl::pdf line $doc $page $right $top $margin $top -width 0.6
    ztcl::pdf line $doc $page $margin $top $margin $bottom -width 0.6

    set want_mark ""
    if {[string is true -strict [dict get $card want]]} {
        set want_mark "Want"
    }
    set values [dict create \
        number [Clean [dict get $card number]] \
        player [Clean [dict get $card player]] \
        team [Clean [dict get $card team]] \
        year [Clean [dict get $card year]] \
        grade [Clean [dict get $card grade]] \
        want $want_mark]

    foreach field {number player team year grade want} {
        lassign [dict get $columns $field] x width
        set text [FitText $doc $font 10 [dict get $values $field] $width]
        Text $doc $page $font 10 $x $y $text
    }
}

# Shows one line of text when it is not empty.
proc cardbox::checklist::Text {doc page font size x y text} {
    if {$text ne ""} {
        ztcl::pdf text $doc $page $font $size $x $y $text -ligatures 0
    }
}

# Returns text with each control character as a space, and no space at
# the ends. A card field of one line has no control character already.
proc cardbox::checklist::Clean {text} {
    regsub -all {[\u0000-\u001f\u007f]} $text " " text
    return [string trim $text]
}

# Returns text cut to width, with "..." when it is too long.
proc cardbox::checklist::FitText {doc font size text width} {
    if {$text eq "" || [ztcl::pdf measure $doc $font $size $text] <= $width} {
        return $text
    }
    while {$text ne ""} {
        set text [string range $text 0 end-1]
        set candidate "[string trimright $text]..."
        if {[ztcl::pdf measure $doc $font $size $candidate] <= $width} {
            return $candidate
        }
    }
    return "..."
}