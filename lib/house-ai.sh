#!/usr/bin/env bash
# lib/house-ai.sh — AI provider & model config for The House
#
# Loaded automatically by house-common.sh (SCRIPT_DIR must be set by caller).
# Exposes: get_ai_cmd ROLE [AUTO_MODE]
#
# ROLE:      planner | worker | jerry | qa
# AUTO_MODE: --auto  (skip-permissions for Claude; --auto for opencode)
#
# Config file: $SCRIPT_DIR/house-model.conf  (KEY=VALUE, editable via dashboard)

[[ -n "${_HOUSE_AI_LOADED:-}" ]] && return 0
_HOUSE_AI_LOADED=1

# ─── Internal config state (prefixed to avoid collisions) ────────────────────

_HAI_PROVIDER="claude"
_HAI_PLANNER_MODEL=""
_HAI_WORKER_MODEL=""
_HAI_JERRY_MODEL=""
_HAI_QA_MODEL=""
_HAI_API_KEY=""
_HAI_BASE_URL=""
_HAI_API_KEY_ENV=""
_HAI_REASONING_EFFORT=""

# ─── Load house-model.conf ───────────────────────────────────────────────────

_HAI_CONF="${SCRIPT_DIR}/house-model.conf"

if [ -f "$_HAI_CONF" ]; then
  while IFS= read -r _hai_line || [ -n "$_hai_line" ]; do
    [[ "$_hai_line" =~ ^[[:space:]]*# ]]  && continue
    [[ "$_hai_line" =~ ^[[:space:]]*$ ]]  && continue
    _hai_k="${_hai_line%%=*}"
    _hai_v="${_hai_line#*=}"
    _hai_k="${_hai_k//[[:space:]]/}"
    _hai_v="${_hai_v#"${_hai_v%%[![:space:]]*}"}"
    _hai_v="${_hai_v%"${_hai_v##*[![:space:]]}"}"
    case "$_hai_k" in
      HOUSE_PROVIDER)      _HAI_PROVIDER="$_hai_v" ;;
      HOUSE_PLANNER_MODEL) _HAI_PLANNER_MODEL="$_hai_v" ;;
      HOUSE_WORKER_MODEL)  _HAI_WORKER_MODEL="$_hai_v" ;;
      HOUSE_JERRY_MODEL)   _HAI_JERRY_MODEL="$_hai_v" ;;
      HOUSE_QA_MODEL)      _HAI_QA_MODEL="$_hai_v" ;;
      HOUSE_API_KEY)       _HAI_API_KEY="$_hai_v" ;;
      HOUSE_BASE_URL)      _HAI_BASE_URL="$_hai_v" ;;
      HOUSE_API_KEY_ENV)   _HAI_API_KEY_ENV="$_hai_v" ;;
      HOUSE_REASONING_EFFORT) _HAI_REASONING_EFFORT="$_hai_v" ;;
    esac
  done < "$_HAI_CONF"
fi

# ─── Warn on settings the active provider cannot honour ──────────────────────
#
# HOUSE_REASONING_EFFORT rides on opencode's --variant flag. No other supported
# CLI exposes a reasoning-effort knob (the Gemini CLI has none), so silently
# dropping it would leave the user believing a model is thinking harder than it
# is. Say so on stderr instead.
#
# All checks in this section run once at load time, not inside get_ai_cmd —
# that's called per task and would spam the log with repeat warnings.

_hai_warn() { printf 'house-ai: %s\n' "$1" >&2; }

case "$_HAI_PROVIDER" in
  claude|gemini|openai|opencode) ;;
  *) _hai_warn "unknown provider \"$_HAI_PROVIDER\" — falling back to claude. Valid: claude | gemini | openai | opencode." ;;
esac

if [ "$_HAI_PROVIDER" = "openai" ]; then
  _hai_warn "provider \"openai\" is unmaintained — no matching CLI ships with The House. Use HOUSE_PROVIDER=opencode with an openai/... model instead."
fi

if [ -n "$_HAI_REASONING_EFFORT" ]; then
  case "$_HAI_REASONING_EFFORT" in
    none|low|medium|high) ;;
    *)
      _hai_warn "HOUSE_REASONING_EFFORT=\"$_HAI_REASONING_EFFORT\" is not one of none|low|medium|high — dropping it. opencode silently ignores unknown variants, so the model would have run at default effort."
      _HAI_REASONING_EFFORT=""
      ;;
  esac
fi

if [ -n "$_HAI_REASONING_EFFORT" ] && [ "$_HAI_PROVIDER" != "opencode" ]; then
  printf 'house-ai: HOUSE_REASONING_EFFORT=%s ignored — provider "%s" has no reasoning-effort flag. Route the model through HOUSE_PROVIDER=opencode to use it.\n' \
    "$_HAI_REASONING_EFFORT" "$_HAI_PROVIDER" >&2
fi

if [ -n "$_HAI_BASE_URL" ] && { [ "$_HAI_PROVIDER" = "opencode" ] || [ "$_HAI_PROVIDER" = "gemini" ]; }; then
  _hai_warn "HOUSE_BASE_URL ignored — provider \"$_HAI_PROVIDER\" takes its endpoint from elsewhere (opencode: ~/.config/opencode/opencode.json; the Gemini CLI has no base-URL flag)."
fi

# ─── Inject credentials into environment ─────────────────────────────────────

# For the opencode provider, models are written "provider/model" (e.g.
# scaleway/glm-5.2). Derive the env var that upstream provider expects, but only
# when every configured role model agrees on one provider — a mixed-provider
# config can't be served by a single HOUSE_API_KEY, so we leave it alone rather
# than exporting the key to the wrong place.
# `export "$name=$value"` with a name bash cannot accept ("BAD-NAME") is a fatal
# error, not a soft failure — it aborts the whole source under `set -e`. Screen
# the name first so a typo in HOUSE_API_KEY_ENV degrades to a warning.
_hai_valid_var_name() {
  [[ "$1" =~ ^[a-zA-Z_][a-zA-Z0-9_]*$ ]]
}

_hai_uniform_key_env() {
  local prefix="" _m _p
  for _m in "$_HAI_PLANNER_MODEL" "$_HAI_WORKER_MODEL" "$_HAI_JERRY_MODEL" "$_HAI_QA_MODEL"; do
    [ -n "$_m" ] || continue
    _p="${_m%%/*}"
    # No prefix at all, or a leading slash leaving an empty one ("/glm-5.2").
    { [ -z "$_p" ] || [ "$_p" = "$_m" ]; } && return 1
    if [ -z "$prefix" ]; then
      prefix="$_p"
    elif [ "$_p" != "$prefix" ]; then
      return 1                              # mixed providers
    fi
  done
  [ -n "$prefix" ] || return 1
  printf '%s_API_KEY' "$(printf '%s' "$prefix" | tr '[:lower:]-' '[:upper:]_')"
}

if [ -n "$_HAI_API_KEY" ]; then
  case "$_HAI_PROVIDER" in
    claude) export ANTHROPIC_API_KEY="$_HAI_API_KEY" ;;
    gemini) export GEMINI_API_KEY="$_HAI_API_KEY" ;;
    openai) export OPENAI_API_KEY="$_HAI_API_KEY" ;;
    opencode)
      # opencode normally reads credentials from its own store (`opencode
      # providers`), so HOUSE_API_KEY is optional here.
      _hai_env="$_HAI_API_KEY_ENV"
      if [ -n "$_hai_env" ] && ! _hai_valid_var_name "$_hai_env"; then
        _hai_warn "HOUSE_API_KEY_ENV=\"$_hai_env\" is not a valid shell variable name — key not exported. Use letters, digits and underscores, not starting with a digit."
      elif [ -n "$_hai_env" ]; then
        export "$_hai_env=$_HAI_API_KEY"
      elif _hai_env=$(_hai_uniform_key_env) && _hai_valid_var_name "$_hai_env"; then
        export "$_hai_env=$_HAI_API_KEY"
        _hai_warn "exporting $_hai_env from HOUSE_API_KEY (derived from the model prefix). Override with HOUSE_API_KEY_ENV if that provider expects a different variable — amazon-bedrock, for example, wants AWS_* credentials."
      else
        _hai_warn "HOUSE_API_KEY set but not exported — cannot tell which provider it belongs to (role models span more than one provider, or carry no \"provider/\" prefix). Set HOUSE_API_KEY_ENV to name the target variable."
      fi
      ;;
  esac
fi

if [ -n "$_HAI_BASE_URL" ]; then
  case "$_HAI_PROVIDER" in
    claude) export ANTHROPIC_BASE_URL="$_HAI_BASE_URL" ;;
    openai) export OPENAI_BASE_URL="$_HAI_BASE_URL" ;;
    # opencode takes endpoints from its own config, not the environment —
    # point a custom endpoint at it via ~/.config/opencode/opencode.json.
  esac
fi

# ─── Command builder ─────────────────────────────────────────────────────────
#
# Usage: cmd=$(get_ai_cmd ROLE [AUTO_MODE])
# Then:  $cmd "task description here" >> log 2>&1 &
#
# The task prompt is always appended as the last argument by the caller.

get_ai_cmd() {
  local role="${1:-worker}"
  local auto_mode="${2:-}"

  local model=""
  case "$role" in
    planner) model="$_HAI_PLANNER_MODEL" ;;
    worker)  model="$_HAI_WORKER_MODEL" ;;
    jerry)   model="$_HAI_JERRY_MODEL" ;;
    qa)      model="$_HAI_QA_MODEL" ;;
  esac

  local cmd=""
  case "$_HAI_PROVIDER" in
    claude)
      cmd="claude -p"
      [ -n "$model" ] && cmd="$cmd --model $model"
      [ "$auto_mode" = "--auto" ] && cmd="$cmd --dangerously-skip-permissions"
      ;;
    gemini)
      # Google Gemini CLI: gemini -y --model MODEL -p "prompt"
      cmd="gemini -y"
      [ -n "$model" ] && cmd="$cmd --model $model"
      cmd="$cmd -p"
      ;;
    openai)
      # OpenAI-compatible CLI: openai [--model MODEL] "prompt"
      cmd="openai"
      [ -n "$model" ] && cmd="$cmd --model $model"
      ;;
    opencode)
      # opencode CLI: opencode run [--auto] -m provider/model [--variant EFFORT] "prompt"
      # Model must carry its provider prefix (e.g. scaleway/glm-5.2) — this is
      # how The House reaches any models.dev provider, GLM on Scaleway included.
      cmd="opencode run"
      [ "$auto_mode" = "--auto" ] && cmd="$cmd --auto"
      [ -n "$model" ] && cmd="$cmd -m $model"
      [ -n "$_HAI_REASONING_EFFORT" ] && cmd="$cmd --variant $_HAI_REASONING_EFFORT"
      ;;
    *)
      # Unknown provider — fall back to Claude
      cmd="claude -p"
      [ "$auto_mode" = "--auto" ] && cmd="$cmd --dangerously-skip-permissions"
      ;;
  esac

  printf '%s' "$cmd"
}

# ─── Summary line (for startup logs) ─────────────────────────────────────────

get_ai_summary() {
  local planner="${_HAI_PLANNER_MODEL:-default}"
  local worker="${_HAI_WORKER_MODEL:-default}"
  local jerry="${_HAI_JERRY_MODEL:-default}"
  local qa="${_HAI_QA_MODEL:-default}"
  printf 'provider=%s planner=%s worker=%s jerry=%s qa=%s' \
    "$_HAI_PROVIDER" "$planner" "$worker" "$jerry" "$qa"
}

# ─── QA Output Parsing ───────────────────────────────────────────────────────
#
# Usage: errors=$(parse_qa_output "$raw_output")
# Status: 0 = PASS, 1 = FAIL (errors in stdout), 2 = UNKNOWN (warnings/ambiguous)

parse_qa_output() {
  local output="$1"
  if echo "$output" | grep -q "QA_RESULT:PASS"; then
    return 0
  elif echo "$output" | grep -q "QA_RESULT:FAIL"; then
    echo "$output" | sed -n '/QA_RESULT:FAIL/,$p' | tail -n +2 | head -30
    return 1
  else
    return 2
  fi
}
