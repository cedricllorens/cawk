# ------------------------------------------------------------
# cawk is subject to a MIT open-source licence
# please refer to the MIT licence file for further information
# ------------------------------------------------------------
# cawk is Copyright (C) 2024-2027 by Cedric Llorens
# ------------------------------------------------------------
# role : pre-audit execution targets (database/scripts/database_preaudit.script, before the audit: ticket, maintenance window, VPN...)
# (see CLAUDE.md, Build System Architecture; same recipes as Makefile.support.postaudit.mk)


.PHONY: \
  preaudit_run preaudit_run_audit

# no clean prerequisite: it would remove the compiled tests of every context, even of an audit being assessed
preaudit_run: check_audit check_hold_audit.preaudit_run tests_target_common database_target_sh
	@$(call cawk_audit_script_run,preaudit)
	@$(call cawk_flow_release,preaudit_run)

preaudit_run_audit: tests_target_common database_target_sh
	@$(call cawk_audit_script_run_all,preaudit)
