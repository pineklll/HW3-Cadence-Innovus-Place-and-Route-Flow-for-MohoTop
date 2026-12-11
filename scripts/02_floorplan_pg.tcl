read_db dbs/01_init.enc/

##1.define block size
##core = 692.72 x 322.8 ; two 319.425 x 169.195 SRAMs side by side at the top
create_floorplan -die_size  {700 330 3.64 3.6 3.64 3.6}
check_floorplan -report_density

##2.place memory (rom on the left, ram on the right), pins facing down (R0)
place_inst [get_db insts topArea_soc/rom_m/core_u/sramHl55_2/u] {23.075 152.205} r0 -fixed
place_inst [get_db insts topArea_soc/ram_u/core_u/sramHl55_2/u] {357.5 152.205} r0 -fixed
set_db [get_db insts -if ".base_cell.class==block"] .place_status fixed

##rows only in the free cell area: no rows/rails underneath the SRAM macros
delete_row -all
create_row -site M31_CORE_9T -area {3.64 3.6 696.28 152.2}


# GPIO read, write and output enable share one physical interface per bit.
# M2 enters vertically from the bottom. M3 enters horizontally from the sides.
set_db assign_pins_edit_in_batch true
set planned {}
proc pin_at {name layer x y} {
    global planned
    edit_pin -pin [list $name] -layer $layer -assign [list $x $y] -snap TRACK -fix_overlap 1
    lappend planned $name
}
for {set bit 0} {$bit < 32} {incr bit} {
    set x [expr {44.0 + 19.0*$bit}]
    foreach signal {read write writeEnable} offset {0.0 4.0 8.0} {
        pin_at [format {io_pins_gpio_0_%s[%d]} $signal $bit] M2 [expr {$x+$offset}] 0
    }
}
foreach name {clk rst burn fprog_sel fprog_sclk fprog_mosi fprog_miso flash_sel flash_sclk flash_mosi flash_miso} y {26 36 48 66 73 80 87 106 113 120 127} {
    pin_at io_pins_$name M3 0 $y
}
foreach name {uart_rx uart_tx spi_sel spi_sclk spi_mosi spi_miso} y {38 48 86 96 106 116} {
    pin_at io_pins_$name M3 700 $y
}
set_db assign_pins_edit_in_batch false
if {[lsort $planned] ne [lsort [get_object_name [get_ports *]]]} {error "Pin plan does not match MohoTop ports"}
set_db [get_db ports] .place_status fixed

##6.add halo
create_place_halo -all_blocks -halo_deltas  {3 0 3 5}


##8.set dont use cell
set dontuse_ref " \
                *DEL* \
                *FILL* \
                *ANT* \
                *TAP* \
                *CLK* \
                *X20AR9 \
                *X05AR9 \
                *X20AL9 \
                *X05AL9 \
                *TIE0* \
                *TIE1* \
                *G* \
                "
foreach cell $dontuse_ref {
        echo "set_dont_use $cell true"
        set_dont_use $cell true
}

##9.add tap cell
set_dont_use TAP01CR9 false
add_well_taps -cell TAP01CR9 -cell_interval 50 -prefix WELLTAP -checker_board
set_dont_use TAP01CR9 true


write_db ./dbs/02_floorplan.enc

##10.create power stripe
connect_global_net VDD -type pgpin -pin_base_name VCCK -all -verbose
connect_global_net VDD -type pgpin -pin_base_name VDD -all -verbose
connect_global_net VDD -type tie_hi -pin_base_name VCCK -all -verbose
connect_global_net VSS -type pgpin -pin_base_name GNDK -all -verbose
connect_global_net VSS -type pgpin -pin_base_name VSS -all -verbose
connect_global_net VSS -type tie_lo -pin_base_name GNDK -all -verbose


set_db add_stripes_stacked_via_bottom_layer M1
set_db add_stripes_stacked_via_top_layer M4
add_stripes -nets {VDD VSS} \
            -layer M6 \
	    -direction vertical \
	    -width 6 \
            -spacing 1.5 \
            -set_to_set_distance 30 \
            -start_from left \
            -start_offset 1 \
            -extend_to design_boundary

set_db add_stripes_stacked_via_bottom_layer M5
set_db add_stripes_stacked_via_top_layer M6
add_stripes -nets {VDD VSS} \
            -layer M5 \
	    -direction horizontal \
	    -width 6 \
            -spacing 1.5 \
            -set_to_set_distance 30 \
            -start_from bottom \
            -start_offset 1 \
            -extend_to design_boundary

## M4 straps only in the channels beside the macros: the SRAM M3 power pins
## are on the left edge of each macro, and M4 is obstructed inside the macro.
## They stop at the top M5 stripe so they do not leave dangling ends.
set_db add_stripes_stacked_via_bottom_layer M4
set_db add_stripes_stacked_via_top_layer M5
add_stripes -nets {VDD VSS} \
            -layer M4 \
            -direction vertical \
            -width 1 \
            -spacing 1 \
            -set_to_set_distance 10 \
            -start_from left \
            -start_offset 1 \
            -area {5 152.205 22 307}

add_stripes -nets {VDD VSS} \
            -layer M4 \
            -direction vertical \
            -width 1 \
            -spacing 1 \
            -set_to_set_distance 10 \
            -start_from left \
            -start_offset 1 \
            -area {343 152.205 357 307}

add_stripes -nets {VDD VSS} \
            -layer M4 \
            -direction vertical \
            -width 1 \
            -spacing 1 \
            -set_to_set_distance 10 \
            -start_from left \
            -start_offset 1 \
            -area {678 152.205 695 307}


route_special -nets {VDD VSS} \
              -connect {block_pin} \
	      -core_pin_layer M1 \
	      -block_pin_target stripe \
	      -block_pin_layer_range {M3 M3} \
	      -layer_change_range {M3 M4} \
	      -crossover_via_layer_range {M3 M4} \
	      -allow_jogging 1 \
	      -allow_layer_change 1

## dense M4 grid over the standard-cell rows: the follow-pin rails are
## stacked M1->M4 here and then reach M5/M6
set_db add_stripes_stacked_via_bottom_layer M4
set_db add_stripes_stacked_via_top_layer M5
add_stripes -nets {VDD VSS} \
            -layer M4 -direction vertical -width 1 -spacing 1 \
            -set_to_set_distance 10 -start_from left -start_offset 1 \
            -area {3.64 3.6 696.28 152.2}

## connect the core-pin (standard-cell/tap) rails to the M5/M6 grid.  This has
## to run with the full layer range; the block-pin pass above is restricted to
## M3/M4 so it cannot route through the SRAM M2/M3 obstructions.
route_special -nets {VDD VSS} \
	      -connect {core_pin} \
	      -core_pin_layer M1 \
	      -core_pin_target stripe \
	      -layer_change_range {M1 M6} \
	      -crossover_via_layer_range {M1 M6} \
	      -allow_jogging 1 \
	      -allow_layer_change 1

delete_drc_markers
check_drc -limit 0

write_def -floorplan -netlist -routing ./floorplan/MohoTop_floorplan.def
write_db ./dbs/02_floorplan_pg.enc

exit
