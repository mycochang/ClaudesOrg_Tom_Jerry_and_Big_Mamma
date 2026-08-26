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

test_opencode_command() {
  echo "Testing opencode command construction..."

  _HAI_PROVIDER="opencode"
  _HAI_WORKER_MODEL="scaleway/glm-5.2"
  _HAI_QA_MODEL="scaleway/qwen3.6-35b-a3b"
  _HAI_REASONING_EFFORT=""

  local worker_cmd
  worker_cmd=$(get_ai_cmd worker "")
  echo "Constructed worker cmd: '$worker_cmd'"

  if [ "$worker_cmd" != "opencode run -m scaleway/glm-5.2" ]; then
    echo "FAIL: Expected 'opencode run -m scaleway/glm-5.2' (got: '$worker_cmd')"
    return 1
  fi

  # --auto must map to opencode's own --auto, and precede the model flag
  local auto_cmd
  auto_cmd=$(get_ai_cmd qa "--auto")
  echo "Constructed QA cmd: '$auto_cmd'"

  if [ "$auto_cmd" != "opencode run --auto -m scaleway/qwen3.6-35b-a3b" ]; then
    echo "FAIL: Expected 'opencode run --auto -m scaleway/qwen3.6-35b-a3b' (got: '$auto_cmd')"
    return 1
  fi

  # Every role resolves its own model, not just worker/qa
  _HAI_PLANNER_MODEL="scaleway/glm-5.2"
  _HAI_JERRY_MODEL="scaleway/qwen3-coder-30b-a3b-instruct"
  local planner_cmd jerry_cmd
  planner_cmd=$(get_ai_cmd planner "")
  jerry_cmd=$(get_ai_cmd jerry "--auto")

  if [ "$planner_cmd" != "opencode run -m scaleway/glm-5.2" ]; then
    echo "FAIL: planner role resolved wrong (got: '$planner_cmd')"
    return 1
  fi

  if [ "$jerry_cmd" != "opencode run --auto -m scaleway/qwen3-coder-30b-a3b-instruct" ]; then
    echo "FAIL: jerry role resolved wrong (got: '$jerry_cmd')"
    return 1
  fi

  # Reasoning effort surfaces as --variant
  _HAI_REASONING_EFFORT="high"
  local variant_cmd
  variant_cmd=$(get_ai_cmd worker "--auto")
  echo "Constructed variant cmd: '$variant_cmd'"

  if [ "$variant_cmd" != "opencode run --auto -m scaleway/glm-5.2 --variant high" ]; then
    echo "FAIL: Expected --variant high appended (got: '$variant_cmd')"
    return 1
  fi
  _HAI_REASONING_EFFORT=""

  echo "PASS: test_opencode_command"
  return 0
}

test_opencode_key_env_derivation() {
  echo "Testing opencode API key env derivation..."

  # Uniform provider prefix -> derive SCALEWAY_API_KEY
  _HAI_PLANNER_MODEL="scaleway/glm-5.2"
  _HAI_WORKER_MODEL="scaleway/glm-5.2"
  _HAI_JERRY_MODEL="scaleway/qwen3-coder-30b-a3b-instruct"
  _HAI_QA_MODEL=""

  local derived
  set +e
  derived=$(_hai_uniform_key_env)
  local derived_status=$?
  set -e

  if [ "$derived_status" -ne 0 ] || [ "$derived" != "SCALEWAY_API_KEY" ]; then
    echo "FAIL: Expected SCALEWAY_API_KEY (got: '$derived', status $derived_status)"
    return 1
  fi

  # Mixed providers -> refuse to guess
  _HAI_JERRY_MODEL="openrouter/z-ai/glm-5.2"
  set +e
  derived=$(_hai_uniform_key_env)
  derived_status=$?
  set -e

  if [ "$derived_status" -eq 0 ]; then
    echo "FAIL: Expected refusal on mixed providers (got: '$derived')"
    return 1
  fi

  # Bare model name with no provider prefix -> refuse
  _HAI_PLANNER_MODEL="glm-5.2"
  _HAI_WORKER_MODEL=""
  _HAI_JERRY_MODEL=""
  set +e
  derived=$(_hai_uniform_key_env)
  derived_status=$?
  set -e

  if [ "$derived_status" -eq 0 ]; then
    echo "FAIL: Expected refusal on unprefixed model (got: '$derived')"
    return 1
  fi

  echo "PASS: test_opencode_key_env_derivation"
  return 0
}

test_unknown_provider_warning() {
  echo "Testing unknown provider warning..."

  local tmp_dir
  tmp_dir=$(mktemp -d)

  cat > "$tmp_dir/house-model.conf" <<EOF
HOUSE_PROVIDER=opencod
HOUSE_WORKER_MODEL=x
EOF
  local bad_warn
  bad_warn=$(SCRIPT_DIR="$tmp_dir" bash -c "source '$REPO_DIR/lib/house-ai.sh'" 2>&1 >/dev/null)

  cat > "$tmp_dir/house-model.conf" <<EOF
HOUSE_PROVIDER=opencode
HOUSE_WORKER_MODEL=scaleway/glm-5.2
EOF
  local good_warn
  good_warn=$(SCRIPT_DIR="$tmp_dir" bash -c "source '$REPO_DIR/lib/house-ai.sh'" 2>&1 >/dev/null)

  rm -rf "$tmp_dir"

  if [[ "$bad_warn" != *'unknown provider "opencod"'* ]]; then
    echo "FAIL: Expected unknown-provider warning (got: '$bad_warn')"
    return 1
  fi

  if [[ "$bad_warn" != *"falling back to claude"* ]]; then
    echo "FAIL: Expected fallback-to-claude message (got: '$bad_warn')"
    return 1
  fi

  if [[ "$good_warn" == *"unknown provider"* ]]; then
    echo "FAIL: Expected no unknown-provider warning for valid provider (got: '$good_warn')"
    return 1
  fi

  echo "PASS: test_unknown_provider_warning"
  return 0
}

test_openai_provider_deprecated() {
  echo "Testing openai provider deprecation warning..."

  local tmp_dir
  tmp_dir=$(mktemp -d)

  cat > "$tmp_dir/house-model.conf" <<EOF
HOUSE_PROVIDER=openai
HOUSE_WORKER_MODEL=gpt-4o
EOF
  local openai_warn
  openai_warn=$(SCRIPT_DIR="$tmp_dir" bash -c "source '$REPO_DIR/lib/house-ai.sh'" 2>&1 >/dev/null)

  cat > "$tmp_dir/house-model.conf" <<EOF
HOUSE_PROVIDER=opencode
HOUSE_WORKER_MODEL=scaleway/glm-5.2
EOF
  local opencode_warn
  opencode_warn=$(SCRIPT_DIR="$tmp_dir" bash -c "source '$REPO_DIR/lib/house-ai.sh'" 2>&1 >/dev/null)

  rm -rf "$tmp_dir"

  if [[ "$openai_warn" != *'provider "openai" is unmaintained'* ]]; then
    echo "FAIL: Expected openai-deprecation warning (got: '$openai_warn')"
    return 1
  fi

  if [[ "$opencode_warn" == *"unmaintained"* ]]; then
    echo "FAIL: Expected no deprecation warning for opencode (got: '$opencode_warn')"
    return 1
  fi

  echo "PASS: test_openai_provider_deprecated"
  return 0
}

test_invalid_reasoning_effort_dropped() {
  echo "Testing invalid HOUSE_REASONING_EFFORT is dropped..."

  local tmp_dir
  tmp_dir=$(mktemp -d)

  cat > "$tmp_dir/house-model.conf" <<EOF
HOUSE_PROVIDER=opencode
HOUSE_WORKER_MODEL=scaleway/glm-5.2
HOUSE_REASONING_EFFORT=maximum
EOF

  local invalid_cmd invalid_warn
  invalid_cmd=$(SCRIPT_DIR="$tmp_dir" bash -c "source '$REPO_DIR/lib/house-ai.sh'; get_ai_cmd worker --auto" 2>"$tmp_dir/stderr.log")
  invalid_warn=$(cat "$tmp_dir/stderr.log")

  rm -rf "$tmp_dir"

  if [[ "$invalid_warn" != *"is not one of none|low|medium|high"* ]]; then
    echo "FAIL: Expected invalid-effort warning (got: '$invalid_warn')"
    return 1
  fi

  if [[ "$invalid_cmd" == *"--variant"* ]]; then
    echo "FAIL: Invalid effort must be dropped from cmd (got: '$invalid_cmd')"
    return 1
  fi

  local effort
  for effort in none low medium high; do
    tmp_dir=$(mktemp -d)
    cat > "$tmp_dir/house-model.conf" <<EOF
HOUSE_PROVIDER=opencode
HOUSE_WORKER_MODEL=scaleway/glm-5.2
HOUSE_REASONING_EFFORT=$effort
EOF
    local valid_cmd valid_warn
    valid_cmd=$(SCRIPT_DIR="$tmp_dir" bash -c "source '$REPO_DIR/lib/house-ai.sh'; get_ai_cmd worker --auto" 2>"$tmp_dir/stderr.log")
    valid_warn=$(cat "$tmp_dir/stderr.log")
    rm -rf "$tmp_dir"

    if [ -n "$valid_warn" ]; then
      echo "FAIL: Expected no warning for effort '$effort' (got: '$valid_warn')"
      return 1
    fi

    if [[ "$valid_cmd" != *"--variant $effort"* ]]; then
      echo "FAIL: Expected --variant $effort in cmd (got: '$valid_cmd')"
      return 1
    fi
  done

  echo "PASS: test_invalid_reasoning_effort_dropped"
  return 0
}

test_base_url_ignored_warning() {
  echo "Testing HOUSE_BASE_URL ignored warning..."

  local tmp_dir
  tmp_dir=$(mktemp -d)

  cat > "$tmp_dir/house-model.conf" <<EOF
HOUSE_PROVIDER=opencode
HOUSE_WORKER_MODEL=scaleway/glm-5.2
HOUSE_BASE_URL=https://example.invalid/v1
EOF
  local opencode_warn
  opencode_warn=$(SCRIPT_DIR="$tmp_dir" bash -c "source '$REPO_DIR/lib/house-ai.sh'" 2>&1 >/dev/null)

  cat > "$tmp_dir/house-model.conf" <<EOF
HOUSE_PROVIDER=gemini
HOUSE_WORKER_MODEL=gemini-3.7-flash
HOUSE_BASE_URL=https://example.invalid/v1
EOF
  local gemini_warn
  gemini_warn=$(SCRIPT_DIR="$tmp_dir" bash -c "source '$REPO_DIR/lib/house-ai.sh'" 2>&1 >/dev/null)

  cat > "$tmp_dir/house-model.conf" <<EOF
HOUSE_PROVIDER=claude
HOUSE_WORKER_MODEL=claude-sonnet-4-6
HOUSE_BASE_URL=https://example.invalid/v1
EOF
  local claude_warn
  claude_warn=$(SCRIPT_DIR="$tmp_dir" bash -c "source '$REPO_DIR/lib/house-ai.sh'" 2>&1 >/dev/null)

  rm -rf "$tmp_dir"

  if [[ "$opencode_warn" != *"HOUSE_BASE_URL ignored"* ]]; then
    echo "FAIL: Expected HOUSE_BASE_URL ignored warning for opencode (got: '$opencode_warn')"
    return 1
  fi

  if [[ "$gemini_warn" != *"HOUSE_BASE_URL ignored"* ]]; then
    echo "FAIL: Expected HOUSE_BASE_URL ignored warning for gemini (got: '$gemini_warn')"
    return 1
  fi

  if [[ "$claude_warn" == *"HOUSE_BASE_URL ignored"* ]]; then
    echo "FAIL: Expected no HOUSE_BASE_URL warning for claude (got: '$claude_warn')"
    return 1
  fi

  echo "PASS: test_base_url_ignored_warning"
  return 0
}

test_api_key_export_paths() {
  echo "Testing HOUSE_API_KEY export paths..."

  local tmp_dir
  tmp_dir=$(mktemp -d)

  # (a) uniform prefix -> derived SCALEWAY_API_KEY is really exported
  cat > "$tmp_dir/house-model.conf" <<EOF
HOUSE_PROVIDER=opencode
HOUSE_PLANNER_MODEL=scaleway/glm-5.2
HOUSE_WORKER_MODEL=scaleway/glm-5.2
HOUSE_JERRY_MODEL=scaleway/qwen3-coder-30b-a3b-instruct
HOUSE_QA_MODEL=scaleway/qwen3.6-35b-a3b
HOUSE_API_KEY=sk-testvalue
EOF
  local uniform_out
  uniform_out=$(SCRIPT_DIR="$tmp_dir" bash -c "source '$REPO_DIR/lib/house-ai.sh'; echo \"\${SCALEWAY_API_KEY:-unset}\"" 2>"$tmp_dir/stderr.log")
  local uniform_warn
  uniform_warn=$(cat "$tmp_dir/stderr.log")

  if [[ "$uniform_warn" != *"exporting SCALEWAY_API_KEY"* ]]; then
    echo "FAIL: Expected 'exporting SCALEWAY_API_KEY' message (got: '$uniform_warn')"
    rm -rf "$tmp_dir"
    return 1
  fi

  if [ "$uniform_out" != "sk-testvalue" ]; then
    echo "FAIL: Expected SCALEWAY_API_KEY=sk-testvalue exported (got: '$uniform_out')"
    rm -rf "$tmp_dir"
    return 1
  fi

  # (b) mixed prefixes -> refuse to guess, nothing leaked into the env
  cat > "$tmp_dir/house-model.conf" <<EOF
HOUSE_PROVIDER=opencode
HOUSE_PLANNER_MODEL=scaleway/glm-5.2
HOUSE_WORKER_MODEL=scaleway/glm-5.2
HOUSE_JERRY_MODEL=openrouter/foo
HOUSE_QA_MODEL=openrouter/foo
HOUSE_API_KEY=sk-testvalue
EOF
  local mixed_out
  mixed_out=$(SCRIPT_DIR="$tmp_dir" bash -c "source '$REPO_DIR/lib/house-ai.sh'; echo \"\${SCALEWAY_API_KEY:-unset} \${OPENROUTER_API_KEY:-unset}\"" 2>"$tmp_dir/stderr.log")
  local mixed_warn
  mixed_warn=$(cat "$tmp_dir/stderr.log")

  if [[ "$mixed_warn" != *"not exported"* ]]; then
    echo "FAIL: Expected 'not exported' warning for mixed providers (got: '$mixed_warn')"
    rm -rf "$tmp_dir"
    return 1
  fi

  if [ "$mixed_out" != "unset unset" ]; then
    echo "FAIL: Expected no derived key exported for mixed providers (got: '$mixed_out')"
    rm -rf "$tmp_dir"
    return 1
  fi

  # (c) explicit HOUSE_API_KEY_ENV -> honoured, no derivation warning
  cat > "$tmp_dir/house-model.conf" <<EOF
HOUSE_PROVIDER=opencode
HOUSE_PLANNER_MODEL=scaleway/glm-5.2
HOUSE_WORKER_MODEL=scaleway/glm-5.2
HOUSE_JERRY_MODEL=scaleway/glm-5.2
HOUSE_QA_MODEL=scaleway/glm-5.2
HOUSE_API_KEY=sk-testvalue
HOUSE_API_KEY_ENV=CUSTOM_TOKEN
EOF
  local explicit_out
  explicit_out=$(SCRIPT_DIR="$tmp_dir" bash -c "source '$REPO_DIR/lib/house-ai.sh'; echo \"\${CUSTOM_TOKEN:-unset}\"" 2>"$tmp_dir/stderr.log")
  local explicit_warn
  explicit_warn=$(cat "$tmp_dir/stderr.log")

  rm -rf "$tmp_dir"

  if [ "$explicit_out" != "sk-testvalue" ]; then
    echo "FAIL: Expected CUSTOM_TOKEN=sk-testvalue exported (got: '$explicit_out')"
    return 1
  fi

  if [[ "$explicit_warn" == *"derived from the model prefix"* ]]; then
    echo "FAIL: Expected no 'derived from the model prefix' warning with explicit HOUSE_API_KEY_ENV (got: '$explicit_warn')"
    return 1
  fi

  echo "PASS: test_api_key_export_paths"
  return 0
}

test_key_env_hyphen_and_empty() {
  echo "Testing _hai_uniform_key_env hyphen normalization and empty case..."

  _HAI_PLANNER_MODEL="amazon-bedrock/foo"
  _HAI_WORKER_MODEL="amazon-bedrock/foo"
  _HAI_JERRY_MODEL="amazon-bedrock/foo"
  _HAI_QA_MODEL="amazon-bedrock/foo"

  local derived
  set +e
  derived=$(_hai_uniform_key_env)
  local derived_status=$?
  set -e

  if [ "$derived_status" -ne 0 ] || [ "$derived" != "AMAZON_BEDROCK_API_KEY" ]; then
    echo "FAIL: Expected AMAZON_BEDROCK_API_KEY (got: '$derived', status $derived_status)"
    return 1
  fi

  _HAI_PLANNER_MODEL=""
  _HAI_WORKER_MODEL=""
  _HAI_JERRY_MODEL=""
  _HAI_QA_MODEL=""

  set +e
  derived=$(_hai_uniform_key_env)
  derived_status=$?
  set -e

  if [ "$derived_status" -eq 0 ]; then
    echo "FAIL: Expected refusal when all role models are empty (got: '$derived')"
    return 1
  fi

  echo "PASS: test_key_env_hyphen_and_empty"
  return 0
}

test_reasoning_effort_warning() {
  echo "Testing reasoning-effort warning for providers that cannot honour it..."

  # The warning fires at load time, so each case needs its own subshell with its
  # own house-model.conf.
  local tmp_dir
  tmp_dir=$(mktemp -d)

  _run_case() {
    local provider="$1" model="$2"
    cat > "$tmp_dir/house-model.conf" <<EOF
HOUSE_PROVIDER=$provider
HOUSE_WORKER_MODEL=$model
HOUSE_REASONING_EFFORT=medium
EOF
    SCRIPT_DIR="$tmp_dir" bash -c "source '$REPO_DIR/lib/house-ai.sh'" 2>&1 >/dev/null
  }

  local gemini_warn opencode_warn
  gemini_warn=$(_run_case gemini gemini-3.7-flash)
  opencode_warn=$(_run_case opencode google/gemini-3.7-flash)

  rm -rf "$tmp_dir"

  if [[ "$gemini_warn" != *"HOUSE_REASONING_EFFORT=medium ignored"* ]]; then
    echo "FAIL: Expected a warning for provider 'gemini' (got: '$gemini_warn')"
    return 1
  fi

  if [ -n "$opencode_warn" ]; then
    echo "FAIL: Expected no warning for provider 'opencode' (got: '$opencode_warn')"
    return 1
  fi

  echo "PASS: test_reasoning_effort_warning"
  return 0
}

test_invalid_key_env_name() {
  echo "Testing rejection of an unusable HOUSE_API_KEY_ENV name..."

  local tmp_dir; tmp_dir=$(mktemp -d)
  cat > "$tmp_dir/house-model.conf" <<EOF
HOUSE_PROVIDER=opencode
HOUSE_WORKER_MODEL=scaleway/glm-5.2
HOUSE_API_KEY=sk-testvalue
HOUSE_API_KEY_ENV=BAD-NAME
EOF

  # The point of the fix: sourcing must SURVIVE under set -euo pipefail. A bare
  # `export "BAD-NAME=..."` is a fatal error that aborts the whole source.
  local out status
  set +e
  out=$(SCRIPT_DIR="$tmp_dir" bash -c 'set -euo pipefail; source '"$REPO_DIR"'/lib/house-ai.sh; echo SURVIVED' 2>"$tmp_dir/stderr.log")
  status=$?
  set -e
  local warn; warn=$(cat "$tmp_dir/stderr.log")
  rm -rf "$tmp_dir"

  if [ "$status" -ne 0 ] || [ "$out" != "SURVIVED" ]; then
    echo "FAIL: sourcing aborted on an invalid HOUSE_API_KEY_ENV (status $status, out '$out', stderr '$warn')"
    return 1
  fi

  if [[ "$warn" != *"is not a valid shell variable name"* ]]; then
    echo "FAIL: Expected an invalid-variable-name warning (got: '$warn')"
    return 1
  fi

  if [[ "$warn" == *"not a valid identifier"* ]]; then
    echo "FAIL: raw bash export error leaked instead of a house-ai warning (got: '$warn')"
    return 1
  fi

  echo "PASS: test_invalid_key_env_name"
  return 0
}

test_leading_slash_model_refused() {
  echo "Testing that a leading-slash model blocks key derivation..."

  # "/glm-5.2" has no real provider. Mixed with genuine scaleway models it must
  # NOT be treated as agreeing with them.
  _HAI_PLANNER_MODEL="/glm-5.2"
  _HAI_WORKER_MODEL="scaleway/glm-5.2"
  _HAI_JERRY_MODEL="scaleway/glm-5.2"
  _HAI_QA_MODEL="scaleway/glm-5.2"

  local derived status
  set +e
  derived=$(_hai_uniform_key_env)
  status=$?
  set -e

  if [ "$status" -eq 0 ]; then
    echo "FAIL: Expected refusal when one model carries a leading slash (got: '$derived')"
    return 1
  fi

  echo "PASS: test_leading_slash_model_refused"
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
test_opencode_command
test_opencode_key_env_derivation
test_unknown_provider_warning
test_openai_provider_deprecated
test_invalid_reasoning_effort_dropped
test_base_url_ignored_warning
test_api_key_export_paths
test_key_env_hyphen_and_empty
test_invalid_key_env_name
test_leading_slash_model_refused
test_reasoning_effort_warning
test_qa_output_parsing
test_task_analysis_parsing
test_jerry_specialization

