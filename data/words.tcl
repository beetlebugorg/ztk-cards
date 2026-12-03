# The invented word lists of the sample data (docs/dev/spec.md, section 2).
# A caller sources this file. It sets one dict, `cardbox_sample_words`, and
# does nothing else: it calls no proc and reads no file.
# SPDX-License-Identifier: MIT

# A player name is a first name and a last name, a team name is a town and
# a mascot, and a set name is a mascot and a year. Each entry is one word.
# No entry is the name of a real player, team, league, or card maker.
set cardbox_sample_words {
    first {
        Tavi
        Ñelo
        Ilsa
        Cato
        Junie
        Mira
        Oren
        Bex
        Sable
        Lio
        Ondine
        Vesper
    }
    last {
        Rook
        Brávik
        Quill
        Voss
        Pike
        Vale
        Hollow
        Wren
        Fenwick
        Rill
        Thorne
        Alder
    }
    town {
        Bramblewick
        Tarnwick
        Dunmarrow
        Mosswick
        Quillhaven
        Duskmere
        Hollowick
        Alderfen
        Rillford
        Cloverdyke
        Mallowick
        Brackenmoor
    }
    mascot {
        Foxes
        Herons
        Otters
        Comets
        Lanterns
        Kestrels
        Badgers
        Moths
        Thistles
        Drakes
        Willows
        Rooks
    }
}