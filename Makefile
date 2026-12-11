.DEFAULT_GOAL := help

INNOVUS ?= innovus
CPUS ?= 8

.NOTPARALLEL:
.PHONY: help init_design floorplan place_opt cts route_opt chipfinish gui shot

help:
	@printf '%s\n' \
	    'Run separately in order: init_design floorplan place_opt cts route_opt chipfinish' \
	    'Example: make init_design' \
	    'Inspect a checkpoint: make gui GUI_DB=dbs/02_floorplan_pg.enc'

# Each target runs one stage. The last argument is the prerequisite checkpoint.
define run_stage
	@$(if $(3),test -s dbs/$(3).enc/MohoTop.dbinfo || { echo 'Missing dbs/$(3).enc. Run the preceding stage first.' >&2; exit 1; },:)
	@mkdir -p dbs logs rpt floorplan outputs
	@touch logs/.$(1).start
	@date
	$(INNOVUS) -stylus -no_gui -cpus $(CPUS) -log logs/$(1) -files scripts/$(1).tcl
	@test dbs/$(2).enc/MohoTop.dbinfo -nt logs/.$(1).start || { echo 'Stage did not write a new dbs/$(2).enc. Check logs/$(1)*.' >&2; exit 1; }
endef

init_design:
	$(call run_stage,01_init,01_init)

floorplan:
	$(call run_stage,02_floorplan_pg,02_floorplan_pg,01_init)

place_opt:
	$(call run_stage,03_place,03_place,02_floorplan_pg)

cts:
	$(call run_stage,04_cts,04_post_cts_hold,03_place)

route_opt:
	$(call run_stage,05_route_opt,06_route_opt_final,04_post_cts_hold)

chipfinish:
	$(call run_stage,06_chipfinish,07_final,06_route_opt_final)

gui:
	@mkdir -p logs
	$(INNOVUS) -stylus -log logs/gui -files scripts/gui_open.tcl

shot:
	@mkdir -p logs shots
	$(INNOVUS) -stylus -log logs/shot -files scripts/shot.tcl
