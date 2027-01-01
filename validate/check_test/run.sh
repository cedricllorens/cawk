#!/bin/sh
#==============================================================================
# File        : run.sh
# Purpose     : Non-regression of common/check_test.gawk (compliance control of the compiled tests, gmake tests_check_nok)
#               one valid test, then one mutation per rule: shebang, common include, unsubstituted placeholder,
#               @nist800-53_ref format, print_err risk_level against @risk_level
# Usage       : gmake check_validate   (or: sh validate/check_test/run.sh, from the cawk root)
# Note        : fixtures are written in a temporary directory, nothing is created in the tree
#==============================================================================

if [ ! -f Makefile ] || [ ! -d validate/check_test ]; then
	echo "cawk error: run this script from the cawk root ----"
	exit 2
fi

gmake tests_common > /dev/null 2>&1 || { echo "cawk error: gmake tests_common failed ----"; exit 2; }
[ -x common/check_test.gawk ] || { echo "cawk error: common/check_test.gawk is missing or not executable ----"; exit 2; }

. common/cawk_tmpdir.sh
W=$(mktemp -d) || exit 2
trap 'rm -rf "$W"' EXIT
trap 'exit 2' INT TERM
D="$W/tests.cisco-ios"
mkdir -p "$D" || exit 2
F="$D/zz_ok_set.cisco-ios.gawk"
pass=0
fail=0

cat > "$F" <<'EOF'
#!/usr/bin/env -S gawk -f
# @test_name : zz_ok_set.cisco-ios.gawk
# @supplier : cisco-ios
# @purpose : purpose
# @description : description
# @risk_level : high | info
# @actions : actions
# @nist800-53_ref : CM-7(1) | Configuration Management | Ensure something
# @authors : author
@include "common/common.gawk"
BEGINFILE { pass = 1 }
ENDFILE { if (pass) print_err("zz_ok_set.cisco-ios.gawk","ok",0,"high","pass") }
EOF

t() {
	desc="$1"; shift
	if "$@" > /dev/null 2>&1; then pass=$((pass+1)); echo "cawk check_test case pass : $desc"
	else fail=$((fail+1)); echo "cawk check_test case error : $desc"; fi
}

# mutate <name> <sed expression> <expected text of the error>: the mutated test must be refused with that error
mutate() {
	name="$1"; expr="$2"; expected="$3"
	sed "$expr" "$F" > "$D/zz_mut.cisco-ios.gawk"
	sed -i 's/zz_ok_set/zz_mut/g' "$D/zz_mut.cisco-ios.gawk"
	common/check_test.gawk "$D/zz_mut.cisco-ios.gawk" > "$W/out" 2>&1
	t "$name: cawk error shown" grep -q "^cawk error: .*$expected" "$W/out"
	t "$name: no pass line" test "$(grep -c '^cawk test pass' "$W/out")" -eq 0
}

common/check_test.gawk "$F" > "$W/ok.out" 2>&1
t "valid test: pass" grep -q '^cawk test pass : .* OK$' "$W/ok.out"
t "valid test: no cawk error" test "$(grep -c '^cawk error:' "$W/ok.out")" -eq 0

mutate "shebang not gawk" '1s/.*/#!\/bin\/sh/' 'first line is not a gawk shebang'
mutate "common include missing" '/^@include/d' 'missing @include "common\/common.gawk"'
mutate "unsubstituted placeholder" 's/^BEGINFILE { pass = 1 }/BEGINFILE { pass = 1; x = "%SED_GAWK_PATH%" }/' 'unsubstituted placeholder %SED_GAWK_PATH%'
mutate "nist with 2 fields" 's/^# @nist800-53_ref.*/# @nist800-53_ref : CM-7(1) | Configuration Management/' '@nist800-53_ref must have 3 fields'
mutate "nist with a comma" 's/^# @nist800-53_ref.*/# @nist800-53_ref : CM-7, CM-8 | Configuration Management | text/' 'not with a comma'
mutate "nist invalid id" 's/^# @nist800-53_ref.*/# @nist800-53_ref : cm7 | Configuration Management | text/' 'invalid control id'
mutate "print_err risk_level not in @risk_level" 's/"ok",0,"high","pass"/"ok",0,"low","pass"/' 'print_err risk_level="low" is not listed in @risk_level'

echo "cawk check_test cases : $pass pass, $fail error ----"
[ "$fail" -eq 0 ]
