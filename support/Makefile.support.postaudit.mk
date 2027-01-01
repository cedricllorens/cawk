# ------------------------------------------------------------
# cawk is subject to a MIT open-source licence
# please refer to the MIT licence file for further information
# ------------------------------------------------------------
# cawk is Copyright (C) 2024-2027 by Cedric Llorens
# ------------------------------------------------------------
# role : post-audit execution targets (database/scripts/database_postaudit.script, after the audit)
# (see CLAUDE.md, Build System Architecture; same recipes as Makefile.support.preaudit.mk)


.PHONY: \
  postaudit_run postaudit_run_audit

# no clean prerequisite: it would remove the compiled tests of every context, even of an audit being assessed
postaudit_run: check_audit check_hold_audit.postaudit_run tests_target_common database_target_sh
	@$(call cawk_audit_script_run,postaudit)
	@$(call cawk_flow_release,postaudit_run)

postaudit_run_audit: tests_target_common database_target_sh
	@$(call cawk_audit_script_run_all,postaudit)
