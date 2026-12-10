# Layout screenshot for the report. Run through `make shot` (needs a display).
#   SHOT_DB=dbs/03_place.enc SHOT_OUT=shots/stage2.png
source [file join [file dirname [info script]] path.tcl]

set db  [expr {[info exists ::env(SHOT_DB)]  ? $::env(SHOT_DB)  : "$DB_DIR/07_final.enc"}]
set out [expr {[info exists ::env(SHOT_OUT)] ? $::env(SHOT_OUT) : "$SHOT_DIR/final.png"}]
set w   [expr {[info exists ::env(SHOT_W)] ? $::env(SHOT_W) : 1800}]
set h   [expr {[info exists ::env(SHOT_H)] ? $::env(SHOT_H) : 1100}]

file mkdir [file dirname $out]

read_db $db

if {[info exists ::env(SHOT_HIGHLIGHT_CLOCKS)]} {
    gui_highlight [get_db nets -if {.is_clock == true}] -color red
}

gui_fit
gui_dump_picture $out -width $w -height $h

puts "wrote $out"

exit
