set_db init_power_nets {VDD}
set_db init_ground_nets {VSS}

read_physical -lefs {
    /mnt/nfs_share/EE291F/3003/tech.prj/lef/tech/HL055P_7M6X1T4_RDL.lef
    /mnt/nfs_share/EE291F/3003/tech.prj/lef/std/M31GPSC900HL055PR.lef
    /mnt/nfs_share/EE291F/3003/tech.prj/lef/std/M31GPSC900HL055PL.lef
    /mnt/nfs_share/EE291F/3003/tech.prj/lef/mem/mem_hl55_2048x32_sp_m1.plef
}

read_mmmc ./scripts/mmmc.tcl

read_netlist ./input/netlist/MohoTop_syn.v

init_design

write_db ./dbs/01_init.enc

exit
