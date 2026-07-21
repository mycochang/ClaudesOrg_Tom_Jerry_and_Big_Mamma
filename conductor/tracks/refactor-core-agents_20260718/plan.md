# Implementation Plan: Refactor core agents from Claude Code to OpenCode/Gemini CLI

## Phase 1: Core Worker Refactoring (Tom & Spike) [checkpoint: 8b4b811]
- [x] Task: Refactor Tom (Primary Worker) [5b63f9e]
    - [x] Sub-task: Write unit tests for `claude-worker.sh` command construction and output parsing.
    - [x] Sub-task: Implement execution of Gemini CLI in `claude-worker.sh` replacing Claude Code.
- [x] Task: Refactor Spike (QA Enforcer) [232b655]
    - [x] Sub-task: Write unit tests for `claude-qa.sh` validation checks parsing.
    - [x] Sub-task: Implement Gemini CLI integration for tech stack detection and commands in `claude-qa.sh`.
- [x] Task: Conductor - User Manual Verification 'Phase 1: Core Worker Refactoring (Tom & Spike)' (Protocol in workflow.md) [8b4b811]

## Phase 2: Supervisor & Parallel Workers (Big Mamma & Jerry) [checkpoint: 68b3e44]
- [x] Task: Refactor Big Mamma (Supervisor) [b076460]
    - [x] Sub-task: Write unit tests for `claude-supervisor.sh` parallel task evaluation.
    - [x] Sub-task: Implement Gemini CLI calls for task independence evaluation.
- [x] Task: Refactor Jerry (Parallel Workers) [b682b18]
    - [x] Sub-task: Write unit tests for Jerry specialization mapping.
    - [x] Sub-task: Update role prompts to match Gemini CLI capabilities.
- [x] Task: Conductor - User Manual Verification 'Phase 2: Supervisor & Parallel Workers (Big Mamma & Jerry)' (Protocol in workflow.md) [68b3e44]

## Phase 3: Greentext Persona & Skill Packaging
- [ ] Task: Implement Greentext Humor Personalities
    - [ ] Sub-task: Update Tom prompt templates in `claude-worker.sh` to require greentext.
    - [ ] Sub-task: Update Spike prompt templates in `claude-qa.sh` to require greentext.
    - [ ] Sub-task: Update Jerry role prompts in `lib/house-jerry.sh` to require greentext.
- [ ] Task: Package as Gemini Extension Skill
    - [ ] Sub-task: Create skill directory and `SKILL.md` under `~/.gemini/extensions/moar-jerry/`.
    - [ ] Sub-task: Verify skill configuration and accessibility.
- [ ] Task: Conductor - User Manual Verification 'Phase 3: Greentext Persona & Skill Packaging' (Protocol in workflow.md)

## Phase 4: Integration & Cleanup
- [ ] Task: Complete Claude Code Gutting & File Renaming
    - [ ] Sub-task: Rename `claude-worker.sh` -> `house-worker.sh`, `claude-supervisor.sh` -> `house-supervisor.sh`, `claude-qa.sh` -> `house-qa.sh`, `claude-start.sh` -> `house-start.sh`, `claude-stop.sh` -> `house-stop.sh`.
    - [ ] Sub-task: Refactor all references to `claude-*` in scripts, python UI, and configurations to `house-*`.
    - [ ] Sub-task: Clean up any old Claude-related environment variables or configuration comments.
- [ ] Task: End-to-End Testing
    - [ ] Sub-task: Write E2E tests simulating a full task lifecycle (pending -> QA -> done).
    - [ ] Sub-task: Execute and fix any integration issues.
- [ ] Task: Documentation Update
    - [ ] Sub-task: Update `README.md` to reflect the new OpenCode/Gemini CLI usage and renamed files.
- [ ] Task: Conductor - User Manual Verification 'Phase 4: Integration & Cleanup' (Protocol in workflow.md)