#!/usr/bin/env bash
# house-tmux.sh — 📺 Tmux Dashboard for The House
#
# Launches the multi-agent cartoon swarm inside structured tmux windows and panes
# so you can watch Tom, Jerrys, and Big Mamma work in real-time.
#
# Usage:
#   ./house-tmux.sh --jerries 2
#   ./house-tmux.sh --auto --jerries 4

set -euo pipefail

# Check if tmux is installed
if ! command -v tmux &>/dev/null; then
  echo "ERROR: tmux is not installed. Please install tmux to use the dashboard."
  exit 1
fi

# ─── Parse arguments ─────────────────────────────────────────────────────────

JERRIES="2"
ARGS=()

while [[ $# -gt 0 ]]; do
  case "$1" in
    --jerries|-j)
      JERRIES="$2"
      ARGS+=("$1" "$2")
      shift 2
      ;;
    *)
      ARGS+=("$1")
      shift
      ;;
  esac
done

# Ensure logs exist
touch house-worker.log house-qa.log house-supervisor.log house-worker-output.log 2>/dev/null

SESSION_NAME="the-house"

# Kill old session if active
if tmux has-session -t "$SESSION_NAME" 2>/dev/null; then
  echo "Existing tmux session '$SESSION_NAME' detected. Closing it first..."
  tmux kill-session -t "$SESSION_NAME" 2>/dev/null || true
  # Run stop script to clean up processes
  ./house-stop.sh &>/dev/null || true
fi

echo "Launching the House in tmux session '$SESSION_NAME'..."

# Start a new detached tmux session with the Task Console in Window 0
tmux new-session -d -s "$SESSION_NAME" -n "Tasks" "watch -n 2 -t 'cat TASKS.md'"

# ─── Window 1: Orchestrator ───
# Left Pane: Starts the main orchestrator (house-start.sh) which runs in the foreground
tmux new-window -t "$SESSION_NAME":1 -n "Orchestrator" "bash ./house-start.sh ${ARGS[@]:+${ARGS[@]}}"

# Right Pane: Vertical split for Tom's raw output log
tmux split-window -h -t "$SESSION_NAME":1 "touch house-worker-output.log && tail -f house-worker-output.log"

# Select Left Pane (Pane 0) as active
tmux select-pane -t "$SESSION_NAME":1.0

# ─── Window 2: Jerry Swarm ───
if [[ "$JERRIES" -gt 0 ]]; then
  tmux new-window -t "$SESSION_NAME":2 -n "Jerrys" "touch house-parallel-0.log && tail -f house-parallel-0.log"
  
  # Split window for additional Jerries
  for ((i=1; i<JERRIES; i++)); do
    tmux split-window -v -t "$SESSION_NAME":2 "touch house-parallel-$i.log && tail -f house-parallel-$i.log"
    # Balance panes evenly
    tmux select-layout -t "$SESSION_NAME":2 even-vertical
  done
fi

# Default to Orchestrator window on attachment
tmux select-window -t "$SESSION_NAME":1

# Attach to the tmux session
tmux attach-session -t "$SESSION_NAME"
