# EE291F HW3 - Innovus (Stylus) flow for MohoTop
#
#   make init_design   -> dbs/01_init.enc
#   make floorplan     -> dbs/02_floorplan.enc, dbs/02_floorplan_pg.enc, floorplan/MohoTop_floorplan.def
#   make place_opt     -> dbs/03_place.enc
#   make cts           -> dbs/04_cts.enc, dbs/04_post_cts_hold.enc, clock.spec
#   make route_opt     -> dbs/05_route_opt.enc, dbs/06_route_opt_final.enc
#   make chipfinish    -> dbs/07_final.enc, outputs/*, rpt/*
#   make all           == make chipfinish (runs every stage in order)
#
# Each stage target depends on the database the stage writes, so a stage is
# skipped when that database already exists. To redo a stage, run
#   make redo STAGE=place_opt     (or `make clean` to start over)

PROJECT := MohoTop

INNOVUS := innovus -stylus
CPUS    ?= 16

SCRIPTS := scripts
DBS     := dbs
LOGS    := logs
RPT     := rpt
OUTPUTS := outputs
FP      := floorplan
SHOTS   := shots

NAME ?= JichenZhou
ID   ?= 2603000020
PKG  := EE291F_HW3_$(NAME)_$(ID)

PATH_TCL := $(SCRIPTS)/path.tcl

.PHONY: all dirs clean summary checks shot gui package redo
.PHONY: init_design floorplan place_opt cts route_opt chipfinish

all: chipfinish

dirs:
	@mkdir -p $(DBS) $(LOGS) $(RPT) $(OUTPUTS) $(FP) $(SHOTS)

# ---- stage aliases -------------------------------------------------------
init_design: $(DBS)/01_init.enc
floorplan:   $(DBS)/02_floorplan_pg.enc
place_opt:   $(DBS)/03_place.enc
cts:         $(DBS)/04_post_cts_hold.enc
route_opt:   $(DBS)/06_route_opt_final.enc
chipfinish:  $(DBS)/07_final.enc

# ---- stage recipes -------------------------------------------------------
$(DBS)/01_init.enc: $(SCRIPTS)/01_init.tcl $(SCRIPTS)/mmmc.tcl $(PATH_TCL) \
                    input/netlist/MohoTop_syn.v input/sdc/MohoTop.sdc | dirs
	@rm -f $(LOGS)/01_init.log*
	$(INNOVUS) -log $(LOGS)/01_init -files $(SCRIPTS)/01_init.tcl -cpus $(CPUS)

$(DBS)/02_floorplan_pg.enc: $(DBS)/01_init.enc $(SCRIPTS)/02_floorplan_pg.tcl $(PATH_TCL) | dirs
	@rm -f $(LOGS)/02_floorplan_pg.log*
	$(INNOVUS) -log $(LOGS)/02_floorplan_pg -files $(SCRIPTS)/02_floorplan_pg.tcl -cpus $(CPUS)

$(DBS)/03_place.enc: $(DBS)/02_floorplan_pg.enc $(SCRIPTS)/03_place.tcl $(PATH_TCL) | dirs
	@rm -f $(LOGS)/03_place.log*
	$(INNOVUS) -log $(LOGS)/03_place -files $(SCRIPTS)/03_place.tcl -cpus $(CPUS)

$(DBS)/04_post_cts_hold.enc: $(DBS)/03_place.enc $(SCRIPTS)/04_cts.tcl $(PATH_TCL) | dirs
	@rm -f $(LOGS)/04_cts.log*
	$(INNOVUS) -log $(LOGS)/04_cts -files $(SCRIPTS)/04_cts.tcl -cpus $(CPUS)

$(DBS)/06_route_opt_final.enc: $(DBS)/04_post_cts_hold.enc $(SCRIPTS)/05_route_opt.tcl $(PATH_TCL) | dirs
	@rm -f $(LOGS)/05_route_opt.log*
	$(INNOVUS) -log $(LOGS)/05_route_opt -files $(SCRIPTS)/05_route_opt.tcl -cpus $(CPUS)

$(DBS)/07_final.enc: $(DBS)/06_route_opt_final.enc $(SCRIPTS)/06_chipfinish.tcl \
                     $(SCRIPTS)/fix_drc.tcl $(PATH_TCL) | dirs
	@rm -f $(LOGS)/06_chipfinish.log*
	$(INNOVUS) -log $(LOGS)/06_chipfinish -files $(SCRIPTS)/06_chipfinish.tcl -cpus $(CPUS)

# ---- helpers -------------------------------------------------------------
# Remove the database of STAGE and every later stage, so `make STAGE` re-runs it.
#   make redo STAGE=cts && make cts
redo:
	@case "$(STAGE)" in \
	  init_design) rm -rf $(DBS)/*;; \
	  floorplan)   rm -rf $(DBS)/02_* $(DBS)/03_* $(DBS)/04_* $(DBS)/05_* $(DBS)/06_* $(DBS)/07_*;; \
	  place_opt)   rm -rf $(DBS)/03_* $(DBS)/04_* $(DBS)/05_* $(DBS)/06_* $(DBS)/07_*;; \
	  cts)         rm -rf $(DBS)/04_* $(DBS)/05_* $(DBS)/06_* $(DBS)/07_*;; \
	  route_opt)   rm -rf $(DBS)/05_* $(DBS)/06_* $(DBS)/07_*;; \
	  chipfinish)  rm -rf $(DBS)/07_*;; \
	  *) echo "usage: make redo STAGE=init_design|floorplan|place_opt|cts|route_opt|chipfinish"; exit 1;; \
	esac
	@echo "cleared $(STAGE) and later stages"

# Quick QoR readout from the final reports
summary:
	@echo "================ setup (func_libs_ss_c_worst) ================"
	@zcat $(RPT)/final.summary.gz 2>/dev/null | sed -n '/Setup mode/,/All Paths/p' || true
	@echo "================ hold  (func_libs_ff_c_best) ================="
	@zcat $(RPT)/final_hold.summary.gz 2>/dev/null | sed -n '/Hold mode/,/All Paths/p' || true
	@echo "================ checks ======================================"
	@tail -n 3 $(RPT)/final_check_drc.rpt 2>/dev/null || true
	@tail -n 3 $(RPT)/final_check_connectivity.rpt 2>/dev/null || true
	@tail -n 5 $(RPT)/final_check_filler.rpt 2>/dev/null || true

# Innovus message summary of each stage log
checks:
	@for l in $(LOGS)/0*.log; do \
	    [ -f "$$l" ] || continue; \
	    echo "== $$l"; \
	    grep -E "Message Summary|ERROR" "$$l" | tail -n 4; \
	done

# Layout screenshot, e.g.
#   make shot SHOT_DB=dbs/03_place.enc SHOT_OUT=shots/stage2.png
shot: | dirs
	$(INNOVUS) -log $(LOGS)/shot -files $(SCRIPTS)/shot.tcl
	@echo "picture: $${SHOT_OUT:-$(SHOTS)/final.png}"

# Interactive session (needs a display)
gui: | dirs
	$(INNOVUS) -log $(LOGS)/gui -files $(SCRIPTS)/gui_open.tcl

# Submission zip: report.pdf, floorplan DEF, final DEF/GDS/reports
package:
	@test -f report/report.pdf || { echo "build report/report.pdf first"; exit 1; }
	@rm -rf $(PKG) $(PKG).zip
	@mkdir -p $(PKG)/floorplan $(PKG)/final/reports
	cp report/report.pdf $(PKG)/report.pdf
	cp $(FP)/$(PROJECT)_floorplan.def $(PKG)/floorplan/
	cp $(OUTPUTS)/$(PROJECT).def.gz $(OUTPUTS)/$(PROJECT).gds.gz $(PKG)/final/
	cp $(RPT)/check_place.rpt $(RPT)/check_floorplan.rpt \
	   $(RPT)/final_design_summary.rpt $(RPT)/final_power.rpt \
	   $(RPT)/final_check_drc.rpt $(RPT)/final_check_connectivity.rpt \
	   $(RPT)/final_check_filler.rpt $(PKG)/final/reports/
	cp $(RPT)/final_*.tarpt.gz $(PKG)/final/reports/
	zip -r $(PKG).zip $(PKG)
	@echo "wrote $(PKG).zip"

clean:
	rm -rf $(DBS) $(LOGS) $(RPT) $(OUTPUTS) $(FP) $(SHOTS)
