# Initial Concept
An autonomous Claude task processing system featuring a web dashboard and multiple bash scripts representing a household of workers ("The House").

## Target Audience
- Developers looking to automate coding and QA tasks with AI
- Teams needing a localized, git-aware autonomous agent workflow

## Core Features
- **Parallel Workers**: Multiple agents (Tom, Jerrys) process tasks concurrently using file-based IPC and conflict-aware routing.
- **Automated QA**: A dedicated QA agent (Spike) runs build/lint/type checks on completed tasks and auto-queues fixes.
- **Git Synchronization**: A supervisor agent (Big Mamma) safely manages commits, conflict resolution, and pushing to the remote repository.
- **Web Dashboard**: A Flask-based UI (`ui.py` + `ui.html`) to visualize worker states, stream logs, edit the task queue, and specialize agents on the fly.
- **Self-Healing Loop**: The system automatically detects stale/failed tasks and requeues them or instructs agents to fix identified errors.
- **Reusable Agent Swarm Skill**: Package the entire autonomous house architecture as a reusable Gemini CLI / Claude Extension Skill (`moar-jerry`), allowing any higher-level agent to spawn, Specialise, and orchestrate the full "Jerry Swarm" on command.

## Non-Functional Requirements
- **Portability**: Usable via `--location` targeting any git repository.
- **Cost-Efficiency**: Idle hibernation mechanisms to prevent unnecessary token usage.
- **Resilience**: File-based IPC and task locks prevent race conditions in a shared file tree.