# Track Specification: Refactor core agents from Claude Code to OpenCode/Gemini CLI

## Objective
Refactor the bash scripts and agent interactions in "The House" to use OpenCode / Gemini CLI instead of Claude Code.

## Scope
- Modify `claude-worker.sh` (Tom) to execute Gemini CLI for tasks.
- Modify `claude-supervisor.sh` (Big Mamma) to spawn Jerrys using Gemini CLI.
- Modify `claude-qa.sh` (Spike) to run QA checks via Gemini CLI.
- Update prompts and specialized role JSON (`.house-jerry-specs.json` equivalents) to match the new CLI format.
- Ensure the file-based IPC mechanism remains intact and functional.
- **Greentext Personality:** Refactor the system prompts for Tom, Spike, and Jerries to mandate **4chan-style greentext** (`>be me`) reasoning and output logs.
- **Skill Packaging:** Create a custom Gemini CLI Extension Skill (`cartoon-swarm`) so that any high-level AI agent can trigger and orchestrate this autonomous repository on command.

## Out of Scope
- Rewriting the Flask dashboard (it will continue to read the same status files).
- Changing the underlying microservices architecture (the "House" concept remains).

## Requirements
- The system must use Gemini CLI / OpenCode for all LLM interactions.
- The `claude-*.sh` scripts should be renamed or adapted logically.
- Test coverage for the agent integration points must be maintained or established.