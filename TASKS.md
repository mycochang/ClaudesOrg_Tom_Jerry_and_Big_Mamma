# House Task Queue

Tasks are processed top-to-bottom.
- `[ ]` = pending
- `[!]` = in progress (do not edit)
- `[q]` = ready for QA (do not edit)
- `[x]` = done
- `[-]` = failed

## Mamma Instructions

- **Project Type & Tech Stack:** A pure Bash-based multi-agent AI task orchestration system with a Python/Flask-based web dashboard interface.
- **Directory Structure:**
  - Core scripts in the root directory: `house-start.sh`, `house-stop.sh`, `house-supervisor.sh`, `house-worker.sh`, `house-qa.sh`, `house-tmux.sh`, `simulate-dispatch.sh`.
  - Core library helpers in `/lib`: `house-ai.sh`, `house-common.sh`, `house-dispatch.sh`, `house-git.sh`, `house-jerry.sh`, `house-tasks.sh`.
  - Web UI in root: `ui.py` (Flask backend), `ui.html` (interactive web dashboard).
  - Test files in `/tests`: `test_house_ai.sh`, `test_house_e2e.sh`.
- **Key Conventions & Constraints:**
  - Code changes must be made directly to the scripts or markdown documentation without modifying git states.
  - DO NOT execute build, install, test, or git commands during task execution. Big Mamma (the supervisor) handles all git operations (committing, pushing, and merging).
  - Workers use the 4chan-style greentext format (lines starting with `>`) for thought logging and task execution summaries.
- **Testing Expectations:**
  - System is validated by Spike (`house-qa.sh`) which monitors `[q]` tasks and executes the test suite.
  - Ensure all scripts remain POSIX-compliant, shell-parseable (checked with `bash -n`), and robust against edge cases.
- **Files NOT to be Touched:**
  - `house-model.conf.example` (or `house-model.conf` if present, unless explicitly updating keys).
  - `.git/` folder and other internal Git system configurations.

__________________________________________________________________________

[x] WIPE legacy references and document the new house architecture in README.md
    Refactor README.md to remove any lingering references to 'claude-*' or 'Claude Code'
    and update all script and log filenames to their new 'house-*' names. Document
    the new house-tmux.sh dashboard and the moar-jerry OpenCode skill.

[x] UPDATE all helper guides and markdown documentation
    Modify SMART-DISPATCH.md and QUICK-START-SMART-DISPATCH.md to use the renamed
    scripts (house-start.sh, house-stop.sh, house-supervisor.sh) and remove any
    'Claude' references. Ensure all links and file paths are correct.

[x] REFACTOR Mamma Instructions in TASKS.md and clean up the workspace
    Ensure any other markdown files or configurations are clean, and audit the
    repository for any temporary or redundant files from the refactoring.
