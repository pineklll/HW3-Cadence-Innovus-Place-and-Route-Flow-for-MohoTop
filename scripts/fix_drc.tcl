# Keep existing critical wiring wherever a local DRC repair is sufficient.
if {[llength [get_db markers -if {.subtype == "Metal_Short"}]]} {
    route_eco -fix_drc
    delete_drc_markers
    check_drc -limit 0
}
# Rip up only signal nets named by a metal short and keep decap instances in place.
for {set pass 1} {$pass <= 5} {incr pass} {
    set nets {}
    foreach marker [get_db markers -if {.subtype == "Metal_Short"}] {
        set msg [get_db $marker .message]
        foreach {match net} [regexp -all -inline {Regular (?:Wire|Via) of Net ([^[:space:],;]+)} $msg] {
            if {$net ni {VDD VSS}} {lappend nets $net}
        }
    }
    set nets [lsort -unique $nets]
    if {![llength $nets]} {break}
    puts "Decap short repair pass $pass on [llength $nets] signal nets"
    delete_routes -net $nets
    route_eco
    delete_drc_markers
    check_drc -limit 0
}
