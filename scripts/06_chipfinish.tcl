read_db ./dbs/06_route_opt_final.enc/

if {![file exists ./outputs]} {
    file mkdir ./outputs
}

connect_global_net VDD -type pgpin -pin_base_name VCCK -all -verbose
connect_global_net VDD -type pgpin -pin_base_name VDD -all -verbose
connect_global_net VDD -type tie_hi -pin_base_name VCCK -all -verbose
connect_global_net VSS -type pgpin -pin_base_name GNDK -all -verbose
connect_global_net VSS -type pgpin -pin_base_name VSS -all -verbose
connect_global_net VSS -type tie_lo -pin_base_name GNDK -all -verbose

# add filler / decap cells
set_db add_fillers_cells {FILLERC32CR9 FILLERC32CL9 FILLERC16CR9 FILLERC16CL9 FILLERC8CR9 FILLERC8CL9}
add_fillers -check_drc true -honor_preroute_as_obs true -prefix DECAP
set_db add_fillers_cells {FILLER32AR9 FILLER32AL9 FILLER16AR9 FILLER16AL9 FILLER8AR9 FILLER8AL9 FILLER4AR9 FILLER4AL9 FILLER3AR9 FILLER3AL9 FILLER2AR9 FILLER2AL9 FILLER1AR9 FILLER1AL9}
add_fillers -check_drc true -prefix FILLER
check_filler > ./rpt/final_check_filler.rpt

# check place & floorplan
check_place > ./rpt/check_place.rpt
check_floorplan > ./rpt/check_floorplan.rpt

# check connectivity & drc
check_connectivity -ignore_soft_pg_connects -ignore_weak_connects -ignore_dangling_wires
check_drc -limit 0

# Try a local route ECO before rerouting any entire nets.
source ./scripts/fix_drc.tcl
delete_drc_markers
check_drc -limit 0 -out_file ./rpt/final_check_drc.rpt

check_connectivity -ignore_soft_pg_connects -ignore_weak_connects -ignore_dangling_wires -out_file ./rpt/final_check_connectivity.rpt

# final timing on the finished database, with the original SDC uncertainty
set_interactive_constraint_modes [get_db constraint_modes -if {.is_active == true}]
set_clock_uncertainty -setup 0.50 [get_clocks {main_clk}]
set_clock_uncertainty -hold  0.05 [get_clocks {main_clk}]
set_interactive_constraint_modes {}
set_db timing_enable_simultaneous_setup_hold_mode true
time_design -post_route -report_dir rpt -report_prefix final -expanded_views
set_db timing_enable_simultaneous_setup_hold_mode false

# report design summary
report_summary -no_html -out_file ./rpt/final_design_summary.rpt

# report power
report_power -out_file ./rpt/final_power.rpt

## save final files for signoff steps
write_netlist ./outputs/[get_db designs .name].v
write_netlist ./outputs/[get_db designs .name]_pv.v -include_pg -exclude_leaf_cells
write_netlist ./outputs/[get_db designs .name]_pv.v -include_pg -exclude_leaf_cells -phys -exclude_insts_of_cells  {TAP01CR9 FILLER32AR9 FILLER32AL9 FILLER16AR9 FILLER16AL9 FILLER8AR9 FILLER8AL9 FILLER4AR9 FILLER4AL9 FILLER3AR9 FILLER3AL9 FILLER2AR9 FILLER2AL9 FILLER1AR9 FILLER1AL9}
write_mmmc > ./outputs/[get_db designs .name].mmmc
write_def ./outputs/[get_db designs .name].def.gz -netlist -floorplan -routing

# spef file for timing signoff (PT or Tempus)
set_db extract_rc_effort_level signoff
extract_rc
foreach rc_corner [get_db rc_corners .name] {
write_parasitics -spef_file ./outputs/$rc_corner.spef -rc_corner $rc_corner
}


# gds file for physical validation
set map_file "/mnt/nfs_share/EE291F/3003/tech.prj/map/streamout.map"
set cell_gds [list \
/mnt/nfs_share/EE291F/3003/tech.prj/gds/std/M31GPSC900HL055PR.gds \
/mnt/nfs_share/EE291F/3003/tech.prj/gds/std/M31GPSC900HL055PL.gds \
/mnt/nfs_share/EE291F/3003/tech.prj/gds/mem/mem_hl55_2048x32_sp_m1.gds \
]
set_db write_stream_virtual_connection false
write_stream ./outputs/[get_db designs .name].gds.gz  -map_file ${map_file} -merge ${cell_gds} -unit 1000

write_db ./dbs/07_final.enc

exit
