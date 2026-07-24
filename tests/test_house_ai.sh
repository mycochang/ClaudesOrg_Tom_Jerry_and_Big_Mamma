#!/usr/bin/env bash
# tests/test_house_ai.sh — Unit tests for house-ai.sh

set -euo pipefail

# Resolve base repo directory
TEST_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$TEST_DIR/.." && pwd)"

export SCRIPT_DIR="$REPO_DIR"

# Source the ai library
source "$REPO_DIR/lib/house-ai.sh"

test_gemini_command() {
  echo "Testing Gemini command construction..."
  
  # Mock Gemini configuration
  _HAI_PROVIDER="gemini"
  _HAI_WORKER_MODEL="gemini-2.5-pro"
  _HAI_QA_MODEL="gemini-2.5-flash"
  
  # Test worker role command construction
  local worker_cmd
  worker_cmd=$(get_ai_cmd worker "")
  echo "Constructed worker cmd: '$worker_cmd'"
  
  # Assertions
  if [[ "$worker_cmd" != "gemini -y "* || "$worker_cmd" != *"-p" ]]; then
    echo "FAIL: Gemini command must start with 'gemini -y' and end with '-p' (got: '$worker_cmd')"
    return 1
  fi
  
  if [[ "$worker_cmd" != *"--model gemini-2.5-pro"* ]]; then
    echo "FAIL: Gemini command must specify model '--model gemini-2.5-pro' (got: '$worker_cmd')"
    return 1
  fi
  
  # Test qa role command construction
  local qa_cmd
  qa_cmd=$(get_ai_cmd qa "--auto")
  echo "Constructed QA cmd: '$qa_cmd'"
  
  if [[ "$qa_cmd" != "gemini -y "* || "$qa_cmd" != *"-p" ]]; then
    echo "FAIL: Gemini QA command must start with 'gemini -y' and end with '-p' (got: '$qa_cmd')"
    return 1
  fi
  
  if [[ "$qa_cmd" != *"--model gemini-2.5-flash"* ]]; then
    echo "FAIL: Gemini QA command must specify model '--model gemini-2.5-flash' (got: '$qa_cmd')"
    return 1
  fi
  
  echo "PASS: test_gemini_command"
  return 0
}

test_qa_output_parsing() {
  echo "Testing QA output parsing..."
  
  # 1. Test clean PASS
  local pass_output="Some build logs...
QA_RESULT:PASS
Done in 2.5s"
  
  local pass_errors
  set +e
  pass_errors=$(parse_qa_output "$pass_output")
  local pass_status=$?
  set -e
  
  if [ "$pass_status" -ne 0 ]; then
    echo "FAIL: Expected pass_status 0 (PASS) for clean output (got: $pass_status)"
    return 1
  fi
  
  if [ -n "$pass_errors" ]; then
    echo "FAIL: Expected no errors for PASS output (got: '$pass_errors')"
    return 1
  fi

  # 2. Test FAIL with error extraction
  local fail_output="Building project...
QA_RESULT:FAIL
Error on line 42: SyntaxError
Error on line 55: TypeMismatch"
  
  local fail_errors
  set +e
  fail_errors=$(parse_qa_output "$fail_output")
  local fail_status=$?
  set -e
  
  if [ "$fail_status" -ne 1 ]; then
    echo "FAIL: Expected fail_status 1 (FAIL) for error output (got: $fail_status)"
    return 1
  fi
  
  local expected_errors="Error on line 42: SyntaxError
Error on line 55: TypeMismatch"
  if [ "$fail_errors" != "$expected_errors" ]; then
    echo "FAIL: Incorrect extracted errors.
Expected:
$expected_errors
Got:
$fail_errors"
    return 1
  fi

  # 3. Test UNKNOWN/AMBIGUOUS output
  local unknown_output="Could not connect to service or whatever"
  local unknown_errors
  set +e
  unknown_errors=$(parse_qa_output "$unknown_output")
  local unknown_status=$?
  set -e
  
  if [ "$unknown_status" -ne 2 ]; then
    echo "FAIL: Expected unknown_status 2 (UNKNOWN) for ambiguous output (got: $unknown_status)"
    return 1
  fi

  echo "PASS: test_qa_output_parsing"
  return 0
}

test_task_analysis_parsing() {
  echo "Testing task analysis parsing..."
  
  # Source dispatch library so we have the arrays and function (will be defined soon)
  # SCRIPT_DIR must be set
  export SCRIPT_DIR="$REPO_DIR"
  source "$REPO_DIR/lib/house-dispatch.sh"
  
  # Reset arrays
  TASK_COMPLEXITY=()
  TASK_FILES=()
  TASK_TYPE=()
  TASK_ESTIMATED_TIME=()
  
  local mock_output="TASK_LINE:10
COMPLEXITY:heavy
FILES:src/api/routes.ts src/utils/helpers.ts
TYPE:feature
ESTIMATED_TIME:300
---
TASK_LINE:11
COMPLEXITY:light
FILES:README.md
TYPE:docs
ESTIMATED_TIME:30
---"

  # Call parsing function
  parse_analysis_output "$mock_output"
  
  # Assertions
  if [ "${TASK_COMPLEXITY[10]:-}" != "heavy" ] || [ "${TASK_COMPLEXITY[11]:-}" != "light" ]; then
    echo "FAIL: Incorrect complexity parsed (got: '${TASK_COMPLEXITY[10]:-}' and '${TASK_COMPLEXITY[11]:-}')"
    return 1
  fi
  
  if [ "${TASK_FILES[10]:-}" != "src/api/routes.ts src/utils/helpers.ts" ] || [ "${TASK_FILES[11]:-}" != "README.md" ]; then
    echo "FAIL: Incorrect files list parsed (got: '${TASK_FILES[10]:-}' and '${TASK_FILES[11]:-}')"
    return 1
  fi
  
  if [ "${TASK_TYPE[10]:-}" != "feature" ] || [ "${TASK_TYPE[11]:-}" != "docs" ]; then
    echo "FAIL: Incorrect task type parsed"
    return 1
  fi
  
  if [ "${TASK_ESTIMATED_TIME[10]:-}" != "300" ] || [ "${TASK_ESTIMATED_TIME[11]:-}" != "30" ]; then
    echo "FAIL: Incorrect estimated time parsed"
    return 1
  fi

  echo "PASS: test_task_analysis_parsing"
  return 0
}

test_jerry_specialization() {
  echo "Testing Jerry specialization mapping..."
  
  local mock_specs_file="$REPO_DIR/.house-jerry-specs.json"
  
  # Create a mock specs file
  cat > "$mock_specs_file" <<EOF
{
  "0": "backend",
  "1": "frontend",
  "2": "architect"
}
EOF

  # Load the function (which we will define in house-jerry.sh or house-ai.sh soon)
  # SCRIPT_DIR must be set
  export SCRIPT_DIR="$REPO_DIR"
  source "$REPO_DIR/lib/house-jerry.sh"

  local spec_0 spec_1 spec_2 spec_3
  spec_0=$(get_jerry_spec 0)
  spec_1=$(get_jerry_spec 1)
  spec_2=$(get_jerry_spec 2)
  spec_3=$(get_jerry_spec 3) # should default
  
  # Clean up mock file
  rm -f "$mock_specs_file"

  # Assertions
  if [ "$spec_0" != "backend" ]; then
    echo "FAIL: Expected slot 0 to be 'backend' (got: '$spec_0')"
    return 1
  fi
  
  if [ "$spec_1" != "frontend" ]; then
    echo "FAIL: Expected slot 1 to be 'frontend' (got: '$spec_1')"
    return 1
  fi
  
  if [ "$spec_2" != "architect" ]; then
    echo "FAIL: Expected slot 2 to be 'architect' (got: '$spec_2')"
    return 1
  fi
  
  if [ "$spec_3" != "fullstack" ]; then
    echo "FAIL: Expected slot 3 to default to 'fullstack' (got: '$spec_3')"
    return 1
  fi

  echo "PASS: test_jerry_specialization"
  return 0
}

# Run tests
test_gemini_command
test_qa_output_parsing
test_task_analysis_parsing
test_jerry_specialization

