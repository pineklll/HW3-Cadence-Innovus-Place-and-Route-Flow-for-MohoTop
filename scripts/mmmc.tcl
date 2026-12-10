# MMMC: two corners. ss/1.08 V/125 C/cworst for setup, ff/1.32 V/-40 C/cbest for hold.
# The SDC is the course file copied unchanged into input/sdc.

source [file join [file dirname [info script]] path.tcl]

set LIB_PATH $TECH_LIB/lib
set QRC_PATH $TECH_LIB/qrc

set RVT_BEST  "$LIB_PATH/std/M31GPSC900HL055PR_N40CFF1P32_cbest_ccs.lib"
set RVT_WORST "$LIB_PATH/std/M31GPSC900HL055PR_125CSS1P08_cworst_ccs.lib"
set LVT_BEST  "$LIB_PATH/std/M31GPSC900HL055PL_N40CFF1P32_cbest_ccs.lib"
set LVT_WORST "$LIB_PATH/std/M31GPSC900HL055PL_125CSS1P08_cworst_ccs.lib"

set MEM_FF "$LIB_PATH/mem/mem_hl55_2048x32_sp_m1_ff1p32vn40c.lib"
set MEM_SS "$LIB_PATH/mem/mem_hl55_2048x32_sp_m1_ss1p08v125c.lib"

set QRC_CBEST  "$QRC_PATH/cbest/qrcTechFile"
set QRC_CWORST "$QRC_PATH/cworst/qrcTechFile"

create_library_set -name libs_ss \
	-timing [list $RVT_WORST $LVT_WORST $MEM_SS]
create_library_set -name libs_ff \
	-timing [list $RVT_BEST $LVT_BEST $MEM_FF]

create_opcond -name ff1p32vn40c -process 1 -voltage 1.32 -temperature -40
create_opcond -name ss1p08v125c -process 1 -voltage 1.08 -temperature 125

create_timing_condition -name ff1p32vn40c_timingcond \
	-library_sets [list libs_ff] -opcond ff1p32vn40c
create_timing_condition -name ss1p08v125c_timingcond \
	-library_sets [list libs_ss] -opcond ss1p08v125c

create_rc_corner -name c_worst -temperature 125 -qrc_tech $QRC_CWORST
create_rc_corner -name c_best  -temperature -40  -qrc_tech $QRC_CBEST

create_constraint_mode -name func -sdc_files $SDC_FILE

create_delay_corner -name libs_ss_c_worst \
	-timing_condition ss1p08v125c_timingcond -rc_corner c_worst
create_delay_corner -name libs_ff_c_best \
	-timing_condition ff1p32vn40c_timingcond -rc_corner c_best

create_analysis_view -name func_libs_ss_c_worst \
	-constraint_mode func -delay_corner libs_ss_c_worst
create_analysis_view -name func_libs_ff_c_best \
	-constraint_mode func -delay_corner libs_ff_c_best

set_analysis_view -setup [list func_libs_ss_c_worst] \
                  -hold  [list func_libs_ff_c_best]
