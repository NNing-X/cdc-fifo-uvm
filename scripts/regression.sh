#!/bin/sh
set -eu

for tool in "$VLIB" "$VLOG" "$VSIM" "$VCOVER"; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        printf 'QuestaSim command unavailable: %s\n' "$tool" >&2
        exit 127
    fi
done

# Keep each run isolated from the normal work library and earlier results.
repo=$(CDPATH= cd "$(dirname "$0")/.." && pwd)
cd "$repo"
mkdir -p "$1"
output=$(mktemp -d "$1/run.XXXXXXXX")
output=$(CDPATH= cd "$output" && pwd)
printf 'Regression output: %s\n' "$output"
mkdir "$output/logs" "$output/ucdb" "$output/reports" "$output/build"
cd "$output/build"

{
    git -C "$repo" rev-parse HEAD
    git -C "$repo" status --short
    "$VSIM" -version
    printf 'RTL coverage flags: %s\nRandom seeds: %s\n' "$RTL_COV_FLAGS" "$SEEDS"
} > "$output/logs/run_info.txt" 2>&1

if ! "$VLIB" work > "$output/logs/compile.log" 2>&1 ||
   ! "$VLOG" -work work -sv $RTL_COV_FLAGS "$repo"/src/*.sv >> "$output/logs/compile.log" 2>&1 ||
   ! "$VLOG" -work work -sv "$repo/tb/cdc_fifo_if.sv" \
        "+incdir+$repo/tb" "+incdir+$repo/sequences" "+incdir+$repo/tests" \
        "$repo/tb/cdc_fifo_pkg.sv" "$repo/tb/tb_top.sv" >> "$output/logs/compile.log" 2>&1; then
    cat "$output/logs/compile.log" >&2
    exit 1
fi

failed=0
printf 'test\tseed\tresult\n' > "$output/logs/summary.tsv"

run_test() {
    test_name=$1
    seed=$2
    log="$output/logs/${test_name}_${seed}.log"
    db="$output/ucdb/${test_name}_${seed}.ucdb"
    if CDC_FIFO_UCDB="$db" "$VSIM" -c -coverage -onfinish stop \
        -sv_seed "$seed" "work.$TOP" "+UVM_TESTNAME=$test_name" \
        -do 'onerror {quit -code 1 -f}; run -all; coverage save $::env(CDC_FIFO_UCDB); quit -code 0 -f' \
        > "$log" 2>&1 &&
        [ -s "$db" ] &&
        grep -Eq 'UVM_ERROR[[:space:]]*:[[:space:]]*0[[:space:]]*$' "$log" &&
        grep -Eq 'UVM_FATAL[[:space:]]*:[[:space:]]*0[[:space:]]*$' "$log" &&
        grep -Eq '\[SCB_REPORT\].*errors=0[[:space:]]' "$log"; then
        result=PASS
    else
        result=FAIL
        failed=1
    fi
    printf '%s\t%s\t%s\n' "$test_name" "$seed" "$result" >> "$output/logs/summary.tsv"
    printf '%s seed %s %s\n' "$test_name" "$seed" "$result"
}

for test_name in reset_test multiple_write_read_test fifo_full_test fifo_boundary_test; do
    run_test "$test_name" 1
done

for seed in $SEEDS; do
    run_test concurrent_random_test "$seed"
done

if [ "$failed" -ne 0 ]; then
    printf 'Regression failed. See %s/logs/summary.tsv\n' "$output" >&2
    exit 1
fi

"$VCOVER" merge "$output/reports/merged.ucdb" "$output"/ucdb/*.ucdb
"$VCOVER" report -code bcesft -details -output "$output/reports/rtl_coverage.txt" \
    "$output/reports/merged.ucdb"
"$VCOVER" report -cvg -details -output "$output/reports/functional_coverage.txt" \
    "$output/reports/merged.ucdb"
cat "$output/logs/summary.tsv" "$output/reports/rtl_coverage.txt" \
    "$output/reports/functional_coverage.txt" > "$output/reports/coverage_summary.txt"
printf 'Coverage summary: %s/reports/coverage_summary.txt\n' "$output"
