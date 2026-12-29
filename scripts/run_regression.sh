
#!/usr/bin/env bash

# ==============================================
# DMA Controller - Automated Regression Script
# ==============================================

set -euo pipefail

# ==============================================
# 1. Locate project root directory
# ==============================================

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

cd "$PROJECT_ROOT"

echo "========================================"
echo "       DMA REGRESSION TEST SUITE"
echo "========================================"

echo "Project directory: $PROJECT_ROOT"
echo "Started at: $(date)"

START_TIME=$SECONDS

# ==============================================
# 2. Check required simulation tools
# ==============================================

for tool in iverilog vvp; do

    if ! command -v "$tool" > /dev/null 2>&1; then

        echo "ERROR: $tool is not installed."
        exit 1

    fi

done

echo "PASS: Required simulation tools available"

# ==============================================
# 3. Check required source files
# ==============================================

for file in \
    rtl/dma_controller.v \
    tb/dma_controller_tb.v \
    tb/dma_controller_param_tb.v
do

    if [[ ! -f "$file" ]]; then

        echo "ERROR: Missing source file: $file"
        exit 1

    fi

done

echo "PASS: Required source files available"

# ==============================================
# 4. Create simulation output directory
# ==============================================

mkdir -p sim

# ==============================================
# 5. Initialize regression counters
# ==============================================

PASSED=0
FAILED=0

# ==============================================
# 6. Reusable regression function
# ==============================================

run_test() {

    local test_name="$1"
    local top_module="$2"
    local tb_file="$3"
    local sim_file="$4"
    local log_file="$5"
    local pass_marker="$6"

    echo ""
    echo "----------------------------------------"
    echo "Running: $test_name"
    echo "----------------------------------------"

    # Compile RTL and testbench

    echo "[1/3] Compiling..."

    if ! iverilog -g2012 -Wall \
        -s "$top_module" \
        -o "$sim_file" \
        rtl/dma_controller.v \
        "$tb_file" > "$log_file" 2>&1
    then

        echo "FAIL: Compilation failed"
        cat "$log_file"

        FAILED=$((FAILED + 1))
        return 0

    fi

    echo "PASS: Compilation successful"

    # Execute simulation

    echo "[2/3] Simulating..."

    if ! vvp "$sim_file" >> "$log_file" 2>&1; then

        echo "FAIL: Simulation failed"
        tail -n 20 "$log_file"

        FAILED=$((FAILED + 1))
        return 0

    fi

    # Verify expected completion message

    echo "[3/3] Checking results..."

    if ! grep -Fxq "$pass_marker" "$log_file"; then

        echo "FAIL: Expected completion message missing"

        FAILED=$((FAILED + 1))
        return 0

    fi

    # Check for reported failures

    if grep -Eq 'FAIL:|FATAL:|ERROR:' "$log_file"; then

        echo "FAIL: Error detected in simulation log"

        FAILED=$((FAILED + 1))
        return 0

    fi

    PASSED=$((PASSED + 1))

    echo "PASS: $test_name"
    echo "Log file: $log_file"

    tail -n 5 "$log_file"

}

# ==============================================
# 7. Run default DMA regression
# ==============================================

run_test \
    "Default DMA regression" \
    "dma_controller_tb" \
    "tb/dma_controller_tb.v" \
    "sim/dma_sim" \
    "sim/default_regression.log" \
    "ALL DEFAULT DMA TESTS PASSED"

# ==============================================
# 8. Run parameterized DMA regression
# ==============================================

run_test \
    "Parameterized DMA regression" \
    "dma_controller_param_tb" \
    "tb/dma_controller_param_tb.v" \
    "sim/dma_param_sim" \
    "sim/param_regression.log" \
    "ALL PARAMETERIZED DMA TESTS PASSED"

# ==============================================
# 9. Final regression summary
# ==============================================

TOTAL=$((PASSED + FAILED))
ELAPSED=$((SECONDS - START_TIME))

echo ""
echo "========================================"
echo "          REGRESSION SUMMARY"
echo "========================================"

echo "Total test suites : $TOTAL"
echo "Passed            : $PASSED"
echo "Failed            : $FAILED"
echo "Execution time    : ${ELAPSED} seconds"
echo "Completed at      : $(date)"

echo "========================================"

if [[ "$FAILED" -eq 0 ]]; then

    echo "OVERALL REGRESSION: PASS"
    echo "========================================"

    exit 0

else

    echo "OVERALL REGRESSION: FAIL"
    echo "========================================"

    exit 1

fi
