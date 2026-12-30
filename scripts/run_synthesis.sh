
#!/usr/bin/env bash

# ==============================================
# DMA Controller - Lint and Synthesis Automation
# ==============================================

set -euo pipefail

# 1. Locate project root directory

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

cd "$PROJECT_ROOT"

START_TIME=$SECONDS

echo "========================================"
echo "    DMA LINT AND SYNTHESIS SUITE"
echo "========================================"

echo "Project directory: $PROJECT_ROOT"
echo "Started at: $(date)"

# 2. Check required tools

for tool in verilator yosys; do

    if ! command -v "$tool" > /dev/null 2>&1; then
        echo "ERROR: $tool is not installed."
        exit 1
    fi

done

echo "PASS: Required tools available"

verilator --version
yosys -V

# 3. Check RTL source file

RTL_FILE="rtl/dma_controller.v"

if [[ ! -f "$RTL_FILE" ]]; then
    echo "ERROR: RTL source file missing"
    exit 1
fi

echo "PASS: RTL source file available"

# 4. Create output directory

mkdir -p sim

# 5. Initialize result counters

PASSED=0
FAILED=0

# ==============================================
# 6. Reusable lint function
# ==============================================

run_lint() {

    local test_name="$1"
    local log_file="$2"

    shift 2

    echo ""
    echo "----------------------------------------"
    echo "Running: $test_name"
    echo "----------------------------------------"

    if verilator --lint-only -Wall \
        --top-module dma_controller \
        "$@" \
        "$RTL_FILE" > "$log_file" 2>&1
    then

        PASSED=$((PASSED + 1))

        echo "PASS: $test_name"
        echo "Log file: $log_file"

        cat "$log_file"

    else

        FAILED=$((FAILED + 1))

        echo "FAIL: $test_name"

        cat "$log_file"

    fi

}

# ==============================================
# 7. Reusable synthesis function
# ==============================================

run_synthesis() {

    local test_name="$1"
    local log_file="$2"
    local netlist_file="$3"
    local parameter_command="$4"

    echo ""
    echo "----------------------------------------"
    echo "Running: $test_name"
    echo "----------------------------------------"

    if yosys -Q -T -l "$log_file" -p "
        read_verilog $RTL_FILE;
        $parameter_command
        hierarchy -check -top dma_controller;
        synth -top dma_controller;
        check -assert;
        stat;
        write_verilog -noattr $netlist_file;
    " > /dev/null 2>&1
    then

        PASSED=$((PASSED + 1))

        echo "PASS: $test_name"
        echo "Log file: $log_file"
        echo "Netlist: $netlist_file"

        echo ""
        echo "Hardware statistics:"

        grep -E \
        'Number of (wires|wire bits|ports|port bits|memories|processes|cells):' \
        "$log_file" | tail -n 7

    else

        FAILED=$((FAILED + 1))

        echo "FAIL: $test_name"

        if [[ -f "$log_file" ]]; then
            tail -n 30 "$log_file"
        fi

    fi

}

# ==============================================
# 8. Default configuration lint
# ==============================================

run_lint \
    "Default DMA lint" \
    "sim/lint_default.log"

# ==============================================
# 9. Parameterized configuration lint
# ==============================================

run_lint \
    "Parameterized DMA lint" \
    "sim/lint_param.log" \
    -GADDR_WIDTH=16 \
    -GDATA_WIDTH=64 \
    -GCOUNT_WIDTH=16

# ==============================================
# 10. Default configuration synthesis
# ==============================================

run_synthesis \
    "Default DMA synthesis" \
    "sim/synth_default.log" \
    "sim/dma_default_netlist.v" \
    ""

# ==============================================
# 11. Parameterized configuration synthesis
# ==============================================

run_synthesis \
    "Parameterized DMA synthesis" \
    "sim/synth_param.log" \
    "sim/dma_param_netlist.v" \
    "chparam -set ADDR_WIDTH 16 -set DATA_WIDTH 64 -set COUNT_WIDTH 16 dma_controller;"

# ==============================================
# 12. Final summary
# ==============================================

TOTAL=$((PASSED + FAILED))
ELAPSED=$((SECONDS - START_TIME))

echo ""
echo "========================================"
echo "      LINT AND SYNTHESIS SUMMARY"
echo "========================================"

echo "Total checks   : $TOTAL"
echo "Passed         : $PASSED"
echo "Failed         : $FAILED"
echo "Execution time : ${ELAPSED} seconds"
echo "Completed at   : $(date)"

echo "========================================"

if [[ "$FAILED" -eq 0 ]]; then

    echo "OVERALL LINT AND SYNTHESIS: PASS"
    echo "========================================"

    exit 0

else

    echo "OVERALL LINT AND SYNTHESIS: FAIL"
    echo "========================================"

    exit 1

fi
