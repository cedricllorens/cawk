# ------------------------------------------------------------
# cawk is subject to a MIT open-source licence
# please refer to the MIT licence file for further information
# ------------------------------------------------------------
# cawk is Copyright (C) 2024-2027 by Cedric Llorens
# ------------------------------------------------------------
# role : report viewing targets (view_repo, view_run, view_run_error, view_err_repo, view_err_run...)
# (see CLAUDE.md, Build System Architecture)


.PHONY: \
  view_repo view_repo_error view_run view_run_error view_err_repo view_err_run


view_repo: check_supplier
	$(ECHO) "------------------------------------"
	$(ECHO) "---- Assessment all devices" ;\
	$(ECHO) "------------------------------------"
	if [ -f $(REPORT_PATH)/repo/assessment.all$(CSV_EXT) ]; then \
		cat $(REPORT_PATH)/repo/assessment.all$(CSV_EXT) $(VIEW_FILTER); \
	else \
		$(ECHO) "cawk warning: $(REPORT_PATH)/repo/assessment.all$(CSV_EXT) not found, launch <$(GMAKE) check_repo> first ----"; \
	fi
	$(ECHO) "-------------------------"
	$(ECHO) "---- Summary all"
	$(ECHO) "-------------------------"
	if [ -f $(REPORT_PATH)/repo/assessment.all.summary.txt ]; then \
		cat $(REPORT_PATH)/repo/assessment.all.summary.txt; \
	else \
		$(ECHO) "cawk warning: $(REPORT_PATH)/repo/assessment.all.summary.txt not found, launch <$(GMAKE) check_repo> first ----"; \
	fi
	$(ECHO) "cawk view_repo done ----"

view_run: check_audit check_supplier
ifeq ($(strip $(audit)),)
	$(ECHO) "------------------------------------"
	$(ECHO) "---- Assessment all devices"
	$(ECHO) "------------------------------------"
	if [ -f $(REPORT_PATH)/run/assessment.all$(CSV_EXT) ]; then \
	cat $(REPORT_PATH)/run/assessment.all$(CSV_EXT) $(VIEW_FILTER); \
	fi; \
	$(ECHO) "-------------------------"
	$(ECHO) "---- Summary all"
	$(ECHO) "-------------------------"
	if [ -f $(REPORT_PATH)/run/assessment.all.summary.txt ]; then \
		cat $(REPORT_PATH)/run/assessment.all.summary.txt; \
	fi
else
ifeq ($(wildcard $(REPORT_PATH)/run_$(audit)/.),)
	$(ECHO) "cawk error: audit $(audit) does not exist (create it with: $(GMAKE) create_audit audit=$(audit), list the audits with: $(GMAKE) list_audit) ----"
	exit 1
endif
	$(ECHO) "------------------------------------"
	$(ECHO) "---- Assessment $(audit) all devices"
	$(ECHO) "------------------------------------"
	if [ -f $(REPORT_PATH)/run_$(audit)/assessment.all$(CSV_EXT) ]; then \
		cat $(REPORT_PATH)/run_$(audit)/assessment.all$(CSV_EXT) $(VIEW_FILTER) ;\
	fi
	$(ECHO) "---------------------------------"
	$(ECHO) "---- Summary $(audit) all"
	$(ECHO) "---------------------------------"
	if [ -f $(REPORT_PATH)/run_$(audit)/assessment.all.summary.txt ]; then \
		cat $(REPORT_PATH)/run_$(audit)/assessment.all.summary.txt ;\
	fi
endif
	$(ECHO) "cawk view_run done ----"

view_repo_error: check_supplier
	$(ECHO) "------------------------------------"
	$(ECHO) "---- Assessment errors"
	$(ECHO) "------------------------------------"
ifeq ($(strip $(supplier)),)
	if [ -f $(REPORT_PATH)/repo/assessment.all$(CSV_EXT) ]; then \
		$(EGREP) ";error" $(REPORT_PATH)/repo/assessment.all$(CSV_EXT); \
	fi
else
	if [ -f $(REPORT_PATH)/repo/assessment.all$(CSV_EXT) ]; then \
		$(EGREP) ";error" $(REPORT_PATH)/repo/assessment.all$(CSV_EXT) | $(EGREP) "\.$(supplier)\.gawk"; \
	fi
endif
	$(ECHO) "cawk view_repo_error done ----"

view_run_error: check_audit check_supplier
	$(ECHO) "------------------------------------"
	$(ECHO) "---- Assessment errors"
	$(ECHO) "------------------------------------"
ifeq ($(strip $(audit)),)
ifeq ($(strip $(supplier)),)
	if [ -f $(REPORT_PATH)/run/assessment.all$(CSV_EXT) ]; then \
		$(EGREP) ";error" $(REPORT_PATH)/run/assessment.all$(CSV_EXT); \
	fi
else
	if [ -f $(REPORT_PATH)/run/assessment.all$(CSV_EXT) ]; then \
		$(EGREP) ";error" $(REPORT_PATH)/run/assessment.all$(CSV_EXT) | $(EGREP) "\.$(supplier)\.gawk"; \
	fi
endif
else
ifeq ($(strip $(supplier)),)
	if [ -f $(REPORT_PATH)/run_$(audit)/assessment.all$(CSV_EXT) ]; then \
		$(EGREP) ";error" $(REPORT_PATH)/run_$(audit)/assessment.all$(CSV_EXT); \
	fi
else
	if [ -f $(REPORT_PATH)/run_$(audit)/assessment.all$(CSV_EXT) ]; then \
		$(EGREP) ";error" $(REPORT_PATH)/run_$(audit)/assessment.all$(CSV_EXT) | $(EGREP) "\.$(supplier)\.gawk"; \
	fi
endif
endif
	$(ECHO) "cawk view_run_error done ----"


# the cawk error: and cawk warning: lines of the .err of a context (logs/<context>/*.err and the phases not yet moved, logs/phase_err_<context>/*.err), read back: nothing written, nothing cleaned, exit 0
view_err_repo:
	sh $(COMMON_PATH)/view_err.sh repo $(VERBOSE) $(LOGS_PATH)/repo/*.err $(LOGS_PATH)/phase_err_repo/*.err

view_err_run: check_audit
ifeq ($(strip $(audit)),)
	sh $(COMMON_PATH)/view_err.sh run $(VERBOSE) $(LOGS_PATH)/run/*.err $(LOGS_PATH)/backup.all.err $(LOGS_PATH)/restore.all.err $(LOGS_PATH)/phase_err_run/*.err
else
	sh $(COMMON_PATH)/view_err.sh run_$(audit) $(VERBOSE) $(LOGS_PATH)/run_$(audit)/*.err $(LOGS_PATH)/phase_err_run_$(audit)/*.err
endif
