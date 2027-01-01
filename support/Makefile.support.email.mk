# ------------------------------------------------------------
# cawk is subject to a MIT open-source licence
# please refer to the MIT licence file for further information
# ------------------------------------------------------------
# cawk is Copyright (C) 2024-2027 by Cedric Llorens
# ------------------------------------------------------------
# role : email notification targets (email_send, database_email_*)
# (see CLAUDE.md, Build System Architecture)


.PHONY: \
  email_send email_send_audit

email_send: check_not_exclusive check_hold_audit.email_send
ifeq ($(strip $(audit)),)
	$(ECHO) "cawk error: audit= must be set (usage: $(GMAKE) <target> audit=<name>, list the audits with: $(GMAKE) list_audit) ----"
else
ifeq ($(wildcard $(REPORT_PATH)/run_$(audit)/.),)
	$(ECHO) "cawk error: audit $(audit) does not exist (create it with: $(GMAKE) create_audit audit=$(audit), list the audits with: $(GMAKE) list_audit) ----"
else
	mkdir -p $(LOGS_PATH)/run_$(audit); : > $(LOGS_PATH)/run_$(audit)/email.$(audit).err; \
	if $(EGREP) -q "^$(audit) " $(DATABASE_PATH)/db_email.txt; then \
		email_info=$$($(EGREP) "^$(audit) " $(DATABASE_PATH)/db_email.txt); \
		dst=$$($(ECHO) $$email_info | awk '{print $$2}'); \
		cc=$$($(ECHO) $$email_info | awk '{print $$3}'); \
		if [ "$$dst" = "none" ]; then \
			m="dst is none for audit $(audit), email not sent"; $(call cawk_flow_log,warning,email,$(audit)); \
			$(call cawk_flow_end,email,$(audit)); \
			exit 0; \
		fi; \
		if [ -z "$$dst" ]; then \
			m="dst not found for audit $(audit)"; $(call cawk_flow_fail,email,$(audit)); \
		fi; \
		if [ -z "$$(find $(REPORT_PATH)/run_$(audit) -name '*.csv' -type f)" ]; then \
			m="no csv files found in $(REPORT_PATH)/run_$(audit)"; $(call cawk_flow_fail,email,$(audit)); \
		fi; \
		zip -j -9 -q $(REPORT_PATH)/run_$(audit)/assessment.run_$(audit).export.zip $$(find $(REPORT_PATH)/run_$(audit) -type f \( -name '*all.summary.txt' -o -name '*all.idx' -o -name '*all.security$(EMAIL_CSV_TIMELINE)$(CSV_EXT)' $(EMAIL_ZIP_LARGE_NAMES) -o -name '*all.deadbeef$(EMAIL_CSV_TIMELINE)$(CSV_EXT)' -o -name '*all.badformat$(EMAIL_CSV_TIMELINE)$(CSV_EXT)' -o -name '*all.crlf$(EMAIL_CSV_TIMELINE)$(CSV_EXT)' \)) 2>$(LOGS_PATH)/run_$(audit)/email.$(audit).err || { m="export zip creation failed for $(audit) (see $(LOGS_PATH)/run_$(audit)/email.$(audit).err)"; $(call cawk_flow_fail,email,$(audit)); }; \
		summary_att=$(REPORT_PATH)/run_$(audit)/assessment.all.summary.txt; if [ "$(strip $(HTML))" = "yes" ] && [ -f $(REPORT_PATH)/run_$(audit)/assessment.all.summary.html ]; then summary_att=$(REPORT_PATH)/run_$(audit)/assessment.all.summary.html; fi; \
		$(ECHO) "cawk sending audit $(audit) to $$dst ----"; \
		if [ "$$cc" != "none" ]; then \
			if [ -n "$$(find $(REPORT_PATH)/run_$(audit) -name '*all.summary.txt' -type f)" ]; then \
				if cat $(COMMON_PATH)/common_message.txt | mutt -s "cawk $(audit) assessment" -a $$summary_att -a $(REPORT_PATH)/run_$(audit)/assessment.run_$(audit).export.zip -c $$cc -- $$dst 2>>$(LOGS_PATH)/run_$(audit)/email.$(audit).err; then \
					$(ECHO) "cawk email sent successfully ----"; \
				else \
					m="email send failed for $(audit) (see $(LOGS_PATH)/run_$(audit)/email.$(audit).err)"; $(call cawk_flow_fail,email,$(audit)); \
				fi; \
			else \
				m="no summary found in $(REPORT_PATH)/run_$(audit), email not sent"; $(call cawk_flow_fail,email,$(audit)); \
			fi; \
		else \
			if [ -n "$$(find $(REPORT_PATH)/run_$(audit) -name '*all.summary.txt' -type f)" ]; then \
				if cat $(COMMON_PATH)/common_message.txt | mutt -s "cawk $(audit) assessment" -a $$summary_att -a $(REPORT_PATH)/run_$(audit)/assessment.run_$(audit).export.zip -- $$dst 2>>$(LOGS_PATH)/run_$(audit)/email.$(audit).err; then \
					$(ECHO) "cawk email sent successfully ----"; \
				else \
					m="email send failed for $(audit) (see $(LOGS_PATH)/run_$(audit)/email.$(audit).err)"; $(call cawk_flow_fail,email,$(audit)); \
				fi; \
			else \
				m="no summary found in $(REPORT_PATH)/run_$(audit), email not sent"; $(call cawk_flow_fail,email,$(audit)); \
			fi; \
		fi; \
	else \
		m="no email entry found for audit $(audit)"; $(call cawk_flow_fail,email,$(audit)); \
	fi; \
	$(call cawk_flow_end,email,$(audit))
endif
endif
	$(ECHO) "cawk email_send done ----"
	@$(call cawk_flow_release,email_send)

email_send_audit:
	while read -r audit rest; do \
		$(GMAKE) email_send audit=$$audit || exit 1; \
	done < $(DATABASE_PATH)/db_email.txt
	@$(call cawk_flow_total,email)
	$(ECHO) "cawk email_send_audit done ----"
