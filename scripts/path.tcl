# Project layout, resolved from the location of this file (scripts/path.tcl).
# Sourcing this file makes every stage script independent of the run directory.

set ROOT [file normalize [file dirname [file dirname [info script]]]]

set SCRIPT_DIR $ROOT/scripts
set INPUT_DIR  $ROOT/input
set DB_DIR     $ROOT/dbs
set RPT_DIR    $ROOT/rpt
set LOG_DIR    $ROOT/logs
set OUT_DIR    $ROOT/outputs
set FP_DIR     $ROOT/floorplan
set SHOT_DIR   $ROOT/shots

set NETLIST  $INPUT_DIR/netlist/MohoTop_syn.v
set SDC_FILE $INPUT_DIR/sdc/MohoTop.sdc

# Shared, read-only process library
set TECH_LIB /mnt/nfs_share/EE291F/3003/tech.prj
set LEF_TECH $TECH_LIB/lef/tech/HL055P_7M6X1T4_RDL.lef
set LEF_RVT  $TECH_LIB/lef/std/M31GPSC900HL055PR.lef
set LEF_LVT  $TECH_LIB/lef/std/M31GPSC900HL055PL.lef
set LEF_MEM  $TECH_LIB/lef/mem/mem_hl55_2048x32_sp_m1.plef
