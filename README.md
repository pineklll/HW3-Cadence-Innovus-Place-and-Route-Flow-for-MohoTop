# EE291F HW3 MohoTop implementation

Run the stages from the project root in a shell with Cadence Innovus and the
course process libraries available. Run each command separately and inspect its
log and checkpoint before continuing.

| Stage | Command | Main output |
|---|---|---|
| Import | `make init_design` | `dbs/01_init.enc` |
| Floorplan and power grid | `make floorplan` | `dbs/02_floorplan_pg.enc` and `floorplan/MohoTop_floorplan.def` |
| Placement | `make place_opt` | `dbs/03_place.enc` |
| Clock tree synthesis | `make cts` | `dbs/04_post_cts_hold.enc` |
| Routing and optimization | `make route_opt` | `dbs/06_route_opt_final.enc` |
| Chip finish | `make chipfinish` | `dbs/07_final.enc`, `outputs/`, and final reports under `rpt/` |

Each stage invokes Innovus in Stylus mode. Logs go to `logs/`, and the stage
Tcl scripts are in `scripts/`. Append `CPUS=4` to a command to change the
default of eight cores.

With an X display, inspect a checkpoint using
`make gui GUI_DB=dbs/02_floorplan_pg.enc`. Save a layout image using
`make shot SHOT_DB=dbs/02_floorplan_pg.enc SHOT_OUT=shots/floorplan.png`.

## Implementation details

- Import uses the included HW1 Genus netlist and the original course SDC under
  `/mnt/nfs_share/EE291F/3003/FlowPrjRISCV/input/sdc/`. The included SDC copy
  is for reference.
- The floorplan fixes both SRAMs above the standard-cell rows. It groups the
  96 GPIO pins by bit along bottom M2 and puts the other 17 signal pins on
  lower side M3.
- Chip finish inserts decaps and fillers, checks DRC, and tries
  `route_eco -fix_drc` for local repair before the whole-net fallback.
- Final timing runs after the repair with 0.50 ns setup and 0.05 ns hold
  uncertainty on `main_clk`. Review `rpt/final_check_drc.rpt`,
  `rpt/final_check_connectivity.rpt`, `rpt/final_check_filler.rpt`, and
  the setup and hold `rpt/final_*.tarpt.gz` reports.
