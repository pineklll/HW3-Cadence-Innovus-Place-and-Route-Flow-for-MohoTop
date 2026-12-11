read_db ./dbs/04_post_cts_hold.enc/

set_db design_flow_effort extreme
set_db extract_rc_engine post_route
set_db extract_rc_effort_level high
set_db opt_hold_allow_setup_tns_degradation true
set_db opt_hold_cells {BUFX1AL9 BUFX2AL9 BUFX05AL9 BUFX1AR9 BUFX2AR9 BUFX05AR9}

###add tie cell
set_dont_use TIE1X4CR9  false
set_dont_use TIE0X4CR9  false
set_db add_tieoffs_cells {TIE0X4CR9 TIE1X4CR9}
set_db add_tieoffs_max_fanout 20
set_db add_tieoffs_max_distance 20
add_tieoffs -prefix TIE


# Uncertainty Adjustment (temporary, restored before the final timing run)
set_interactive_constraint_modes [get_db constraint_modes -if {.is_active == true}]
set_clock_uncertainty 0.500 [get_clocks {main_clk}]
set_clock_uncertainty 0.050 [get_clocks {main_clk}] -hold
set_interactive_constraint_modes {}

# Aim for positive margin before filler insertion and the final RC extraction.
set_db opt_setup_target_slack 0.035
set_db opt_hold_target_slack 0.030
# route + opt setup #1
route_opt_design -report_prefix route_opt -report_dir ./rpt -setup
write_db ./dbs/05_route_opt.enc/

# opt config
set_analysis_view \
-setup [list func_libs_ss_c_worst] \
-hold [list func_libs_ff_c_best]

set_interactive_constraint_modes [get_db constraint_modes -if {.is_active == true}]
set_clock_uncertainty 0.500 [get_clocks {main_clk}]
set_clock_uncertainty 0.050 [get_clocks {main_clk}] -hold
set_interactive_constraint_modes {}


# opt setup #2
opt_design -post_route -report_dir rpt -report_prefix post_route_setup_2  -setup

# opt hold #3
set_db opt_hold_target_slack 0.035
opt_design -post_route -report_dir rpt -report_prefix post_route_hold_3  -hold

# opt setup + hold #4
opt_design -post_route -report_dir rpt -report_prefix post_route_setup_hold_4 -setup -hold

# Check both corners before spending another post-route iteration.
proc worst_slack {mode} {
    set path [report_timing -$mode -max_paths 1 -collection]
    if {[sizeof_collection $path] != 1} {error "Missing $mode path"}
    return [get_db $path .slack]
}
foreach target {0.040 0.060} {
    set setup_slack [worst_slack late]
    set hold_slack [worst_slack early]
    puts "Post-route margin check: setup=$setup_slack ns, hold=$hold_slack ns"
    if {$setup_slack >= 0.015 && $hold_slack >= 0.015} {break}
    set_db opt_setup_target_slack $target
    set_db opt_hold_target_slack $target
    if {$setup_slack < 0.015} {
        opt_design -post_route -report_dir rpt -report_prefix margin_setup_$target -setup
    }
    if {[worst_slack early] < 0.015} {
        opt_design -post_route -report_dir rpt -report_prefix margin_hold_$target -hold
    }
}

# --- restore the original SDC clock uncertainty before the final timing run ---
set_interactive_constraint_modes [get_db constraint_modes -if {.is_active == true}]
set_clock_uncertainty -setup 0.50 [get_clocks {main_clk}]
set_clock_uncertainty -hold  0.05 [get_clocks {main_clk}]
set_interactive_constraint_modes {}

# timing for full analysis views
set_db timing_enable_simultaneous_setup_hold_mode true
time_design -post_route -report_dir rpt -report_prefix routed -expanded_views
set_db timing_enable_simultaneous_setup_hold_mode false

check_connectivity -ignore_weak_connects -ignore_soft_pg_connects -ignore_dangling_wires
delete_drc_markers
check_drc -limit 0

write_db ./dbs/06_route_opt_final.enc
exit
