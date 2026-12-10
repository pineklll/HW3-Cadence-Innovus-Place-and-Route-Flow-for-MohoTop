source [file join [file dirname [info script]] path.tcl]

read_db $DB_DIR/06_route_opt_final.enc

file mkdir $OUT_DIR

## Decap and filler cells
set_db add_fillers_cells {FILLERC32CR9 FILLERC32CL9 FILLERC16CR9 FILLERC16CL9 FILLERC8CR9 FILLERC8CL9}
add_fillers -prefix DECAP

set_db add_fillers_cells {FILLER32AR9 FILLER32AL9 FILLER16AR9 FILLER16AL9 FILLER8AR9 FILLER8AL9 FILLER4AR9 FILLER4AL9 FILLER3AR9 FILLER3AL9 FILLER2AR9 FILLER2AL9 FILLER1AR9 FILLER1AL9}
add_fillers -prefix FILLER

check_filler > $RPT_DIR/final_check_filler.rpt

connect_global_net VDD -type pgpin  -pin_base_name VCCK -all -verbose
connect_global_net VDD -type pgpin  -pin_base_name VDD  -all -verbose
connect_global_net VDD -type tie_hi -pin_base_name VCCK -all -verbose
connect_global_net VSS -type pgpin  -pin_base_name GNDK -all -verbose
connect_global_net VSS -type pgpin  -pin_base_name VSS  -all -verbose
connect_global_net VSS -type tie_lo -pin_base_name GNDK -all -verbose

## Placement and floorplan checks
check_place     > $RPT_DIR/check_place.rpt
check_floorplan > $RPT_DIR/check_floorplan.rpt

## Connectivity and DRC
check_connectivity -ignore_soft_pg_connects -ignore_weak_connects -ignore_dangling_wires
check_drc -limit 0

## Fix the shorts introduced by decap/filler insertion: delete the affected
## nets and reroute them (the Lab5 fix), then rerun the final checks.
source [file join [file dirname [info script]] fix_drc.tcl]
delete_drc_markers
check_drc -limit 0 -out_file $RPT_DIR/final_check_drc.rpt

check_connectivity -ignore_soft_pg_connects -ignore_weak_connects -ignore_dangling_wires \
                   -out_file $RPT_DIR/final_check_connectivity.rpt

## Final timing on the finished database, with the original SDC uncertainty.
set_interactive_constraint_modes [get_db constraint_modes -if {.is_active == true}]
set_clock_uncertainty -setup 0.50 [get_clocks {main_clk}]
set_clock_uncertainty -hold  0.05 [get_clocks {main_clk}]
set_interactive_constraint_modes {}

set_db timing_enable_simultaneous_setup_hold_mode true
time_design -post_route -report_dir $RPT_DIR -report_prefix final -expanded_views
set_db timing_enable_simultaneous_setup_hold_mode false

## Design summary and power
report_summary -no_html -out_file $RPT_DIR/final_design_summary.rpt
report_power   -out_file $RPT_DIR/final_power.rpt

## Signoff files
write_netlist $OUT_DIR/[get_db designs .name].v
write_netlist $OUT_DIR/[get_db designs .name]_pv.v -include_pg -exclude_leaf_cells
write_mmmc > $OUT_DIR/[get_db designs .name].mmmc
write_def $OUT_DIR/[get_db designs .name].def.gz -netlist -floorplan -routing

## SPEF per RC corner (for timing signoff in PT/Tempus)
set_db extract_rc_effort_level signoff
extract_rc
foreach rc_corner [get_db rc_corners .name] {
    write_parasitics -spef_file $OUT_DIR/$rc_corner.spef -rc_corner $rc_corner
}

## GDS for physical verification
set map_file "$TECH_LIB/map/streamout.map"
set cell_gds [list \
    $TECH_LIB/gds/std/M31GPSC900HL055PR.gds \
    $TECH_LIB/gds/std/M31GPSC900HL055PL.gds \
    $TECH_LIB/gds/mem/mem_hl55_2048x32_sp_m1.gds \
]
set_db write_stream_virtual_connection false
write_stream $OUT_DIR/[get_db designs .name].gds.gz \
             -map_file $map_file -merge $cell_gds -unit 1000

write_db $DB_DIR/07_final.enc

exit
