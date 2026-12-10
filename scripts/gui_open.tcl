# Opens the final database in the Innovus GUI and leaves the session running.
# Override the database with GUI_DB=dbs/03_place.enc.
source [file join [file dirname [info script]] path.tcl]

set db [expr {[info exists ::env(GUI_DB)] ? $::env(GUI_DB) : "$DB_DIR/07_final.enc"}]

puts "Opening $db"
read_db $db
gui_fit
