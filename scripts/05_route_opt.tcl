source [file join [file dirname [info script]] path.tcl]

read_db $DB_DIR/04_post_cts_hold.enc

set_db design_flow_effort extreme
set_db extract_rc_engine post_route
set_db extract_rc_effort_level high
set_db opt_hold_allow_setup_tns_degradation true
set_db opt_hold_cells {BUFX1AL9 BUFX2AL9 BUFX05AL9 BUFX1AR9 BUFX2AR9 BUFX05AR9}

## Tie-off cells
set_dont_use TIE1X4CR9 false
set_dont_use TIE0X4CR9 false
set_db add_tieoffs_cells {TIE0X4CR9 TIE1X4CR9}
set_db add_tieoffs_max_fanout 20
set_db add_tieoffs_max_distance 20
add_tieoffs -prefix TIE

set_interactive_constraint_modes [get_db constraint_modes -if {.is_active == true}]
set_clock_uncertainty 0.500 [get_clocks {main_clk}]
set_clock_uncertainty 0.050 [get_clocks {main_clk}] -hold
set_interactive_constraint_modes {}

## Route and optimize setup
route_opt_design -setup -report_prefix route_opt -report_dir $RPT_DIR
write_db $DB_DIR/05_route_opt.enc

set_analysis_view \
    -setup [list func_libs_ss_c_worst] \
    -hold  [list func_libs_ff_c_best]

set_interactive_constraint_modes [get_db constraint_modes -if {.is_active == true}]
set_clock_uncertainty 0.500 [get_clocks {main_clk}]
set_clock_uncertainty 0.050 [get_clocks {main_clk}] -hold
set_interactive_constraint_modes {}

## Post-route optimization passes
opt_design -post_route -report_dir $RPT_DIR -report_prefix post_route_setup_2 -setup

set_db opt_hold_target_slack 0.010
opt_design -post_route -report_dir $RPT_DIR -report_prefix post_route_hold_3 -hold

opt_design -post_route -report_dir $RPT_DIR -report_prefix post_route_setup_hold_4 -setup -hold

set_db opt_hold_target_slack 0.025
opt_design -post_route -report_dir $RPT_DIR -report_prefix post_route_hold_5 -hold

set_db opt_setup_target_slack 0.030
set_db opt_hold_target_slack  0.030
opt_design -post_route -report_dir $RPT_DIR -report_prefix post_route_final -setup -hold

set_db opt_hold_target_slack 0.050
opt_design -post_route -report_dir $RPT_DIR -report_prefix post_route_hold_7 -hold

## Restore the original SDC clock uncertainty before the final timing run.
set_interactive_constraint_modes [get_db constraint_modes -if {.is_active == true}]
set_clock_uncertainty -setup 0.50 [get_clocks {main_clk}]
set_clock_uncertainty -hold  0.05 [get_clocks {main_clk}]
set_interactive_constraint_modes {}

## Timing on all analysis views
set_db timing_enable_simultaneous_setup_hold_mode true
time_design -post_route -report_dir $RPT_DIR -report_prefix final -expanded_views
set_db timing_enable_simultaneous_setup_hold_mode false

check_connectivity -ignore_weak_connects -ignore_soft_pg_connects -ignore_dangling_wires
delete_drc_markers
check_drc -limit 0

write_db $DB_DIR/06_route_opt_final.enc
exit
