#%SED_GAWK_PATH%

# ------------------------------------------------------------
# cawk is subject to a MIT open-source licence
# please refer to the MIT licence file for further information
#
#
# for %SED_VAR% change like GAWK_PATH, etc. please refer to
# file support/tests.sed for further information
#
# @test_name : linevty_loginauth_set.cisco-cedge.gawk
# @supplier : cisco-cedge
# @purpose : check if a line vty has <login authentication>
# @description : line vty without AAA login authentication can allow unauthorized remote management access without proper credential verification (a line vty without <login authentication> is accepted when <aaa new-model> is set, a local <username> with a secret or password is set and <aaa authentication login default> uses the local method without none, the default list applying to every line without a named list; <login local> on the line is also accepted; the username and aaa statements must precede the line statements; less strict than CIS, which requires <login authentication> on every line)
# @actions : set <login authentication> on line vty with a valid AAA method list, or set <aaa new-model>, a local <username> with a secret and <aaa authentication login default> with the local method without none (please refer to engineering/operations guidelines for further information)
# @nist800-53_ref : IA-2 | Identification and Authentication | Ensure unique identification and authentication of organizational users is configured
# @risk_level : high
# @authors : cedric llorens
# ------------------------------------------------------------

@include %SED_INCLUDE_PATH%

# ----

include(`cawk.m4')

BEGIN {
}

BEGINFILE {
	pass = 1;
	aaanewmodel = 0;
	username = 0;
	logindefault = 0;
}

/^aaa new-model$/ {
	aaanewmodel = 1;
	next;
}

/^username .* (secret|password) / {
	username = 1;
	next;
}

/^aaa authentication login default.*$/ && / (local|local-case)( |$)/ && !/ none( |$)/ {
	logindefault = 1;
	next;
}

dnl MACRO BEGIN --------------------------

m4_cawk_parse_block(

`/^line vty .*$/',`
	linevty = $0;
	linenovty = FNR;
	loginauth = 0;
	transportnone = 0;
',
`/^!$/', `
	if ( loginauth == 0 && transportnone == 0 ) {
		if ( aaanewmodel != 1 || username != 1 || logindefault != 1 ) {
			print_err("linevty_loginauth_set.cisco-cedge.gawk",linevty" : login authentication missing",linenovty,"high","error");
			pass = 0;
		}
	}
',

`/^ (login authentication|login local$|transport input none)/',`
	if ($0 ~ /^ (login authentication|login local$)/) loginauth = 1;
	if ($0 ~ /^ transport input none$/) transportnone = 1;
',
`', `'

)

dnl MACRO END --------------------------

ENDFILE {
	if ( pass ) print_err("linevty_loginauth_set.cisco-cedge.gawk","line vty login authentication is set",0,"high","pass");
}

END {
}
