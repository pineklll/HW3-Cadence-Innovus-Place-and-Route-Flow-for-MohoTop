source [file join [file dirname [info script]] path.tcl]

set_db init_power_nets  {VDD}
set_db init_ground_nets {VSS}

read_physical -lefs [list $LEF_TECH $LEF_RVT $LEF_LVT $LEF_MEM]

read_mmmc $SCRIPT_DIR/mmmc.tcl

read_netlist $NETLIST

init_design

write_db $DB_DIR/01_init.enc

exit
