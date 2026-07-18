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

# Run tests
test_gemini_command
