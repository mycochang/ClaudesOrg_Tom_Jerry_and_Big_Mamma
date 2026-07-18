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

# Run tests
test_gemini_command
test_qa_output_parsing

