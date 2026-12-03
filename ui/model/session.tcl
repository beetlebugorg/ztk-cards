# What this shows: the session of a UI and the navigation intents of the seam.
# APIs: Tcl core only: dict, list, string, regexp, error. No Tk, no native call,
#   no clock, no file, and no random.
# Platforms: each. A view model makes an intent; a renderer applies it.
# SPDX-License-Identifier: MIT

# The session and the navigation intents (docs/dev/spec.md, sections 6.1,
# 6.2, and 12). A session is a value: a dict with the current tab and one
# stack of places for each tab. A place is a dict. The root place of a tab
# has the kind of the tab; an open card adds a place of kind `card` with an
# `id`; a set adds a place of kind `set` with a `name`.
#
# A renderer draws the top place of the current stack and keeps no other
# navigation state. A switch saves the session value and puts it back, so
# the same card or set shows after the switch (section 6.4, rule 6).
#
# An intent is a dict that says what the user asked for: `open-card` with an
# `id`, `show-set` with a `name`, `back`, or `show-tab` with a `tab`. `apply`
# returns a new session and leaves the given session unchanged. A view model
# makes intents; a renderer applies them.

namespace eval cardbox::session {
    # The four tabs of the phone UIs (sections 3 and 4). A caller can give
    # other tab names to `new`.
    variable default_tabs {collection sets want settings}

    namespace export new tabs tab stack current depth at_root? can_go_back? \
        card_id set_name open_card show_set back show_tab apply
}

# cardbox::session::new ?tabs?
#
# Returns a session on the first tab, with one root place in each stack.
# The default tabs are collection, sets, want, and settings. Tab names must
# be non-empty and different.
proc cardbox::session::new {{tabs {}}} {
    variable default_tabs
    if {[llength $tabs] == 0} {
        set tabs $default_tabs
    }
    set stacks [dict create]
    set seen [list]
    foreach tab $tabs {
        if {[string trim $tab] eq ""} {
            error "cardbox::session::new: a tab name must not be empty"
        }
        if {$tab in $seen} {
            error "cardbox::session::new: tab \"$tab\" occurs twice"
        }
        lappend seen $tab
        dict set stacks $tab [list [dict create kind $tab]]
    }
    return [dict create tab [lindex $tabs 0] tabs $tabs stacks $stacks]
}

# cardbox::session::tabs session
#
# Returns the tab names, in their order.
proc cardbox::session::tabs {session} {
    return [dict get $session tabs]
}

# cardbox::session::tab session
#
# Returns the name of the current tab.
proc cardbox::session::tab {session} {
    return [dict get $session tab]
}

# cardbox::session::stack session ?tab?
#
# Returns the places of a tab, root first. The default is the current tab.
proc cardbox::session::stack {session {tab {}}} {
    if {$tab eq ""} {
        set tab [tab $session]
    }
    if {![dict exists $session stacks $tab]} {
        error "cardbox::session: unknown tab \"$tab\""
    }
    return [dict get $session stacks $tab]
}

# cardbox::session::current session ?tab?
#
# Returns the top place of a tab: the place that a renderer draws.
proc cardbox::session::current {session {tab {}}} {
    return [lindex [stack $session $tab] end]
}

# cardbox::session::depth session ?tab?
#
# Returns the number of places of a tab, the root included.
proc cardbox::session::depth {session {tab {}}} {
    return [llength [stack $session $tab]]
}

# cardbox::session::at_root? session ?tab?
#
# True when a tab shows its root place and Back has nowhere to go.
proc cardbox::session::at_root? {session {tab {}}} {
    return [expr {[depth $session $tab] == 1}]
}

# cardbox::session::can_go_back? session ?tab?
#
# True when a tab has a place below its top place.
proc cardbox::session::can_go_back? {session {tab {}}} {
    return [expr {[depth $session $tab] > 1}]
}

# cardbox::session::card_id session ?tab?
#
# Returns the id of the open card of a tab, or the empty string when the top
# place is not a card.
proc cardbox::session::card_id {session {tab {}}} {
    set place [current $session $tab]
    if {[dict get $place kind] eq "card" && [dict exists $place id]} {
        return [dict get $place id]
    }
    return ""
}

# cardbox::session::set_name session ?tab?
#
# Returns the name of the open set of a tab, or the empty string when the top
# place is not a set.
proc cardbox::session::set_name {session {tab {}}} {
    set place [current $session $tab]
    if {[dict get $place kind] eq "set" && [dict exists $place name]} {
        return [dict get $place name]
    }
    return ""
}

# --- the intents -----------------------------------------------------------

# cardbox::session::open_card id
#
# Returns the intent to open a card. The id has the form of core/model.tcl.
proc cardbox::session::open_card {id} {
    CheckCardId $id
    return [dict create kind open-card id $id]
}

# cardbox::session::show_set name
#
# Returns the intent to show a set. The name keeps its spaces and its
# letters outside ASCII.
proc cardbox::session::show_set {name} {
    CheckSetName $name
    return [dict create kind show-set name $name]
}

# cardbox::session::back
#
# Returns the intent to go back one place in the current tab.
proc cardbox::session::back {} {
    return [dict create kind back]
}

# cardbox::session::show_tab tab
#
# Returns the intent to show a tab. The tab keeps its own stack.
proc cardbox::session::show_tab {tab} {
    if {[string trim $tab] eq ""} {
        error "cardbox::session::show_tab: a tab name must not be empty"
    }
    return [dict create kind show-tab tab $tab]
}

# cardbox::session::apply session intent
#
# Returns the session after an intent. `open-card` and `show-set` push a
# place on the current stack, unless that place is already on top. `back`
# removes the top place; at the root it changes nothing. `show-tab` changes
# the current tab and keeps each stack. An unknown intent or tab is an error.
proc cardbox::session::apply {session intent} {
    if {![dict exists $intent kind]} {
        error "cardbox::session::apply: the intent has no kind"
    }
    set kind [dict get $intent kind]
    switch -- $kind {
        open-card {
            if {![dict exists $intent id]} {
                error "cardbox::session::apply: open-card needs an id"
            }
            set wanted [open_card [dict get $intent id]]
            return [Push $session \
                [dict create kind card id [dict get $wanted id]]]
        }
        show-set {
            if {![dict exists $intent name]} {
                error "cardbox::session::apply: show-set needs a name"
            }
            set wanted [show_set [dict get $intent name]]
            return [Push $session \
                [dict create kind set name [dict get $wanted name]]]
        }
        back {
            set places [stack $session]
            if {[llength $places] == 1} {
                return $session
            }
            return [SetStack $session [tab $session] \
                [lrange $places 0 end-1]]
        }
        show-tab {
            if {![dict exists $intent tab]} {
                error "cardbox::session::apply: show-tab needs a tab"
            }
            set tab [dict get $intent tab]
            if {![dict exists $session stacks $tab]} {
                error "cardbox::session::apply: unknown tab \"$tab\""
            }
            dict set session tab $tab
            return $session
        }
        default {
            error "cardbox::session::apply: unknown intent \"$kind\""
        }
    }
}

# --- private helpers -------------------------------------------------------

# The id rule of core/model.tcl: letters, digits, _ and -.
proc cardbox::session::CheckCardId {id} {
    if {![regexp {^[A-Za-z0-9_-]+$} $id]} {
        error "cardbox::session: bad card id \"$id\""
    }
    return $id
}

# A set name is one non-empty line of text, as in core/model.tcl.
proc cardbox::session::CheckSetName {name} {
    if {[string trim $name] eq ""} {
        error "cardbox::session: a set name must not be empty"
    }
    if {[regexp {[\u0000-\u001f\u007f]} $name]} {
        error "cardbox::session: a set name must be one line of text"
    }
    return $name
}

# Returns the session with a place on top of the current stack. The same
# place on top is a fixed point, so a repeated intent adds nothing.
proc cardbox::session::Push {session place} {
    set tab [tab $session]
    set places [stack $session $tab]
    if {[string equal [lindex $places end] $place]} {
        return $session
    }
    lappend places $place
    return [SetStack $session $tab $places]
}

# Returns the session with the stack of one tab replaced.
proc cardbox::session::SetStack {session tab places} {
    dict set session stacks $tab $places
    return $session
}