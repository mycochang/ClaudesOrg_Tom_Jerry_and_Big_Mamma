#!/usr/bin/env bash
# tests/test_house_e2e.sh — End-to-End test for The House

set -euo pipefail

TEST_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$TEST_DIR/.." && pwd)"

# Define E2E sandbox dir under /var/tmp/ as required by project guidelines
SANDBOX="/var/tmp/house_e2e_sandbox_$$"

cleanup_sandbox() {
  echo "Cleaning up sandbox at $SANDBOX..."
  if [ -d "$SANDBOX" ]; then
    # Stop the house if active
    if [ -f "$SANDBOX/.house-start.lock" ]; then
      echo "Stopping active house in sandbox..."
      bash "$REPO_DIR/house-stop.sh" --location "$SANDBOX" || true
    fi
    rm -rf "$SANDBOX"
  fi
}

trap cleanup_sandbox EXIT

echo "Creating E2E sandbox at $SANDBOX..."
mkdir -p "$SANDBOX"
cd "$SANDBOX"

# Initialize Git repository
git init -q
git config user.name "E2E Tester"
git config user.email "e2e@example.com"

# Create a mock remote origin to pass start script remote pre-checks
git remote add origin https://github.com/example/mock-repo.git

# Create a first commit on a dev branch (Mamma refuses to run on master/main directly)
git checkout -b e2e-branch -q
touch initial.txt
git add initial.txt
git commit -m "initial commit" -q

# Set up TASKS.md with a simple shell-creatable task
cat > TASKS.md <<'EOF'
# Claude Task Queue

Tasks are processed top-to-bottom.
- `[ ]` = pending
- `[!]` = in progress (do not edit)
- `[q]` = ready for QA (do not edit)
- `[x]` = done
- `[-]` = failed

## Mamma Instructions

Minimal E2E test environment.

__________________________________________________________________________

[ ] Create a file called hello.txt with exactly the words hello world.
EOF

# Create initial house-model.conf
cat > house-model.conf <<'EOF'
HOUSE_PROVIDER=gemini
HOUSE_PLANNER_MODEL=gemini-2.5-flash
HOUSE_WORKER_MODEL=gemini-2.5-flash
HOUSE_JERRY_MODEL=gemini-2.5-flash
HOUSE_QA_MODEL=gemini-2.5-flash
EOF

# Ensure scripts exist by referencing them from REPO_DIR
# Start the House in sandbox
echo "Starting the House in sandbox..."
bash "$REPO_DIR/house-start.sh" --location "$SANDBOX" --jerries 0 --auto > house-start-stdout.log 2>&1 &
START_PID=$!

echo "House started with PID $START_PID, waiting for task execution..."

# Poll TASKS.md for up to 180 seconds to see if the task becomes [x]
ATTEMPTS=0
MAX_ATTEMPTS=36  # 36 * 5s = 180s
TASK_COMPLETED=false

while [ "$ATTEMPTS" -lt "$MAX_ATTEMPTS" ]; do
  sleep 5
  ATTEMPTS=$((ATTEMPTS + 1))
  
  if [ -f "hello.txt" ]; then
    echo "hello.txt was created!"
  fi
  
  if grep -q '^\[x\] ' TASKS.md; then
    echo "SUCCESS: Task marked as completed in TASKS.md!"
    TASK_COMPLETED=true
    break
  fi
  
  if grep -q '^\[-\] ' TASKS.md; then
    echo "FAIL: Task failed and was marked with [-] in TASKS.md."
    break
  fi
done

# Stop the House cleanly
echo "Stopping the House..."
bash "$REPO_DIR/house-stop.sh" --location "$SANDBOX"

# Final Assertions
if [ "$TASK_COMPLETED" = true ] && [ -f "hello.txt" ] && [ "$(cat hello.txt)" = "hello world" ]; then
  echo "PASS: E2E test completed successfully!"
  exit 0
else
  echo "FAIL: E2E test failed."
  echo "--- TASKS.md ---"
  cat TASKS.md
  echo "--- Supervisor Log ---"
  [ -f "house-supervisor.log" ] && cat house-supervisor.log || echo "No supervisor log"
  echo "--- Worker Log ---"
  [ -f "house-worker.log" ] && cat house-worker.log || echo "No worker log"
  exit 1
fi
