# What this shows: the grade scale, the labels, the sub-grade rule, and centering.
# APIs: Tcl core only: dict, expr, string, regexp, namespace. No Tk, no clock, no file, no random.
# Platforms: each. The grade is a rule of the core, not of a UI.
# SPDX-License-Identifier: MIT

# The grade rules of Cardbox (docs/dev/spec.md, sections 6.2 and 6.9).
#
# The scale has 19 grades from 1 to 10 in half steps. A canonical grade has
# no ".0": "9.0" is "9". The label table of section 6.9 has 12 rows, and the
# centering table has 8 rows. A caller gives the sub-grades, so this file
# reads no card, no clock, and no host state.

namespace eval cardbox::grade {
    # The canonical grades, from the low end to the high end.
    variable grades {1 1.5 2 2.5 3 3.5 4 4.5 5 5.5 6 6.5 7 7.5 8 8.5 9 9.5 10}

    # The labels of section 6.9. Two grades can share a label.
    variable label_by_grade {
        1    Poor
        1.5  Fair
        2    Good
        2.5  Good
        3    {Very Good}
        3.5  {Very Good}
        4    {Very Good-Excellent}
        4.5  {Very Good-Excellent}
        5    Excellent
        5.5  Excellent
        6    Excellent-Mint
        6.5  Excellent-Mint
        7    {Near Mint}
        7.5  {Near Mint}
        8    {Near Mint-Mint}
        8.5  {Near Mint-Mint}
        9    Mint
        9.5  {Gem Mint}
        10   Pristine
    }

    # The four sub-grades of section 6.9, in the order of the card record.
    variable subgrades {corners edges surface centering}

    namespace export grades scale labels subgrades valid? normalize canonical label suggest suggested \
        centering centering_grade centering_ratio ratio_grade
}

# Returns the 19 canonical grades, from 1 to 10 in half steps.
proc cardbox::grade::grades {} {
    variable grades
    return $grades
}

# Returns the scale. This is another name for `grades`.
proc cardbox::grade::scale {} {
    return [grades]
}

# Returns the label table as a dict from a canonical grade to its label.
proc cardbox::grade::labels {} {
    variable label_by_grade
    return $label_by_grade
}

# Returns the four sub-grade fields, in the order of the card record.
proc cardbox::grade::subgrades {} {
    variable subgrades
    return $subgrades
}

# True when the grade is empty or is on the scale. An empty grade is valid
# because the grade of a card is optional. Surrounding spaces are ignored.
proc cardbox::grade::valid? {grade} {
    set text [string trim $grade]
    if {$text eq ""} {
        return 1
    }
    return [GradeSyntax $text]
}

# Returns the canonical form of a grade, or the empty string for no grade.
# "9.0" becomes "9". A bad grade is an error.
proc cardbox::grade::normalize {grade} {
    set text [string trim $grade]
    if {$text eq ""} {
        return ""
    }
    if {![GradeSyntax $text]} {
        error "cardbox::grade::normalize: bad grade \"$grade\": use 1 to 10 in half steps"
    }
    if {[string match {*.0} $text]} {
        return [string range $text 0 end-2]
    }
    return $text
}

# Returns the canonical form. This is another name for `normalize`.
proc cardbox::grade::canonical {grade} {
    return [normalize $grade]
}

# Returns the label of a grade, or the empty string for no grade.
proc cardbox::grade::label {grade} {
    variable label_by_grade
    set canonical [normalize $grade]
    if {$canonical eq ""} {
        return ""
    }
    return [dict get $label_by_grade $canonical]
}

# cardbox::grade::suggest ?corners edges surface centering?
# cardbox::grade::suggest {corners edges surface centering}
# cardbox::grade::suggest card
#
# Returns the suggested grade of section 6.9, or the empty string when no
# sub-grade is present. The mean of the present sub-grades is cut down to a
# half step, and the result is no more than the lowest sub-grade plus 1.
# Empty sub-grades are absent. A present sub-grade must be on the scale.
proc cardbox::grade::suggest {args} {
    set values [SubgradeValues $args]
    set units {}
    foreach value $values {
        if {[string trim $value] eq ""} {
            continue
        }
        if {![valid? $value]} {
            error "cardbox::grade::suggest: bad sub-grade \"$value\": use 1 to 10 in half steps"
        }
        lappend units [ToUnits $value]
    }
    if {![llength $units]} {
        return ""
    }
    set sum 0
    set lowest [lindex $units 0]
    foreach unit $units {
        incr sum $unit
        if {$unit < $lowest} {
            set lowest $unit
        }
    }
    # Integer division of positive units cuts the mean down to a half step.
    set mean [expr {$sum / [llength $units]}]
    set cap [expr {$lowest + 2}]
    if {$mean > $cap} {
        set mean $cap
    }
    if {$mean > 20} {
        set mean 20
    }
    return [FromUnits $mean]
}

# Returns the suggested grade. This is another name for `suggest`.
proc cardbox::grade::suggested {args} {
    return [suggest {*}$args]
}

# Returns four sub-grade values from the arguments of `suggest`.
proc cardbox::grade::SubgradeValues {arglist} {
    variable subgrades
    set count [llength $arglist]
    if {$count == 1} {
        set one [lindex $arglist 0]
        if {$one eq ""} {
            return [lrepeat 4 ""]
        }
        if {[IsSubgradeDict $one]} {
            return [DictSubgrades $one]
        }
        if {[llength $one] == 4} {
            return $one
        }
    } elseif {$count == 4} {
        # Four values, or two field/value pairs.
        if {[IsSubgradeDict $arglist]} {
            return [DictSubgrades $arglist]
        }
        return $arglist
    } elseif {$count > 0 && $count % 2 == 0 && [IsSubgradeDict $arglist]} {
        return [DictSubgrades $arglist]
    }
    error "cardbox::grade::suggest: give four sub-grades, a list of four, or a card"
}

# True when a value is a dict with at least one sub-grade field. A card has
# the four sub-grade fields and other fields; a list of four grades does not.
proc cardbox::grade::IsSubgradeDict {value} {
    variable subgrades
    set count [llength $value]
    if {$count == 0 || $count % 2 != 0} {
        return 0
    }
    if {[catch {dict size $value}]} {
        return 0
    }
    foreach key [dict keys $value] {
        if {$key in $subgrades} {
            return 1
        }
    }
    return 0
}

# Returns the four sub-grade values of a dict, in the order of the card.
proc cardbox::grade::DictSubgrades {dict_value} {
    variable subgrades
    set values {}
    foreach field $subgrades {
        if {[dict exists $dict_value $field]} {
            lappend values [dict get $dict_value $field]
        } else {
            lappend values ""
        }
    }
    return $values
}

# The scale in half steps: 1 is 2, 1.5 is 3, ..., 10 is 20.
proc cardbox::grade::ToUnits {grade} {
    set canonical [normalize $grade]
    if {[string match {*.5} $canonical]} {
        set whole [string range $canonical 0 end-2]
        return [expr {$whole * 2 + 1}]
    }
    return [expr {$canonical * 2}]
}

# The canonical grade of a number of half steps.
proc cardbox::grade::FromUnits {units} {
    set whole [expr {$units / 2}]
    if {$units % 2 == 0} {
        return $whole
    }
    return "$whole.5"
}

# The exact syntax of a grade on the scale, with no surrounding spaces.
proc cardbox::grade::GradeSyntax {text} {
    return [regexp {^([1-9]([.][05])?|10([.]0)?)$} $text]
}

# cardbox::grade::centering_grade left right top bottom
# cardbox::grade::centering_grade {left right} {top bottom}
# cardbox::grade::centering_grade larger smaller
#
# Returns the centering sub-grade. Each pair is the two borders of one axis.
# The worse axis is the one with the larger share of its sum, and section
# 6.9 gives the grade: 55/45 or better is 10, 60/40 is 9, 65/35 is 8, 70/30
# is 7, 80/20 is 6, 85/15 is 5, 90/10 is 4, and worse is 3.
proc cardbox::grade::centering_grade {args} {
    set worse [WorseAxis [CenteringAxes $args]]
    return [GradeForRatio [lindex $worse 0] [lindex $worse 1]]
}

# cardbox::grade::centering_ratio left right top bottom
# cardbox::grade::centering_ratio {left right} {top bottom}
# cardbox::grade::centering_ratio larger smaller
#
# Returns the ratio of the worse axis as "larger/smaller", in whole
# percents, such as "60/40". The larger share is rounded to the nearest
# percent; the grade uses the exact ratio.
proc cardbox::grade::centering_ratio {args} {
    set worse [WorseAxis [CenteringAxes $args]]
    lassign $worse larger sum
    set percent [expr {int(floor(100.0 * $larger / $sum + 0.5))}]
    if {$percent > 100} {
        set percent 100
    }
    return "$percent/[expr {100 - $percent}]"
}

# Returns the centering sub-grade. This is another name for
# `centering_grade`.
proc cardbox::grade::centering {args} {
    return [centering_grade {*}$args]
}

# cardbox::grade::ratio_grade larger smaller
# cardbox::grade::ratio_grade {larger smaller}
# cardbox::grade::ratio_grade larger/smaller
#
# Returns the sub-grade of one ratio, without a second axis.
proc cardbox::grade::ratio_grade {args} {
    if {[llength $args] == 1} {
        set one [lindex $args 0]
        if {[string first / $one] >= 0} {
            return [centering_grade $one]
        }
        if {[llength $one] == 2} {
            return [centering_grade {*}$one]
        }
    }
    if {[llength $args] != 2} {
        error "cardbox::grade::ratio_grade: give the two parts of a ratio"
    }
    return [centering_grade {*}$args]
}

# Returns a list of axis pairs from the arguments of a centering proc.
proc cardbox::grade::CenteringAxes {arglist} {
    if {[llength $arglist] == 1} {
        set one [lindex $arglist 0]
        if {[string first / $one] >= 0} {
            set parts [split $one /]
            if {[llength $parts] != 2} {
                error "cardbox::grade::centering: bad ratio \"$one\""
            }
            return [list [CheckAxis {*}$parts]]
        }
        set count [llength $one]
        if {$count == 4} {
            set arglist $one
        } elseif {$count == 2} {
            return [list [CheckAxis {*}$one]]
        } else {
            error "cardbox::grade::centering: give the borders of two axes"
        }
    }
    set count [llength $arglist]
    if {$count == 4} {
        lassign $arglist left right top bottom
        return [list [CheckAxis $left $right] [CheckAxis $top $bottom]]
    }
    if {$count == 2} {
        lassign $arglist first second
        if {[NonNegative $first] && [NonNegative $second]} {
            return [list [CheckAxis $first $second]]
        }
        if {[llength $first] == 2 && [llength $second] == 2} {
            return [list [CheckAxis {*}$first] [CheckAxis {*}$second]]
        }
    }
    error "cardbox::grade::centering: give the borders of two axes"
}

# Checks one pair of borders and returns it as a list of two numbers.
proc cardbox::grade::CheckAxis {first second} {
    set first [string trim $first]
    set second [string trim $second]
    if {![NonNegative $first] || ![NonNegative $second]} {
        error "cardbox::grade::centering: the borders must be non-negative numbers"
    }
    if {$first + $second <= 0} {
        error "cardbox::grade::centering: the two borders of an axis must not both be zero"
    }
    return [list $first $second]
}

# True for a non-negative decimal number. The syntax keeps out Inf and NaN.
proc cardbox::grade::NonNegative {value} {
    return [regexp {^\+?([0-9]+([.][0-9]*)?|[.][0-9]+)([eE][+-]?[0-9]+)?$} $value]
}

# Returns the larger border and the sum of the worse axis.
proc cardbox::grade::WorseAxis {axes} {
    set best ""
    foreach axis $axes {
        lassign $axis first second
        set larger [expr {$first > $second ? $first : $second}]
        set sum [expr {$first + $second}]
        if {$best eq "" || $larger * [lindex $best 1] > [lindex $best 0] * $sum} {
            set best [list $larger $sum]
        }
    }
    return $best
}

# The grade of a ratio of a larger border to the sum of its axis. The exact
# ratio is compared, so a rounded "90/10" can still be worse than 90/10.
proc cardbox::grade::GradeForRatio {larger sum} {
    foreach {limit grade} {55 10 60 9 65 8 70 7 80 6 85 5 90 4} {
        if {100.0 * $larger <= $limit * $sum} {
            return $grade
        }
    }
    return 3
}