# Technology Stack

## Core Languages
- **Bash**: Primary scripting language used for orchestrating the autonomous agents (Tom, Spike, Big Mamma, Jerry).
- **Python**: Used for the backend of the web dashboard.
- **HTML/JS**: Used for the frontend of the web dashboard.

## Frameworks & Tools
- **Flask**: Python web framework serving the `ui.py` dashboard.
- **Git**: Core version control and state synchronization mechanism managed by the supervisor agent.
- **Gemini CLI / OpenCode**: The AI agent runtimes replacing the original Claude Code implementation.
  - **QA Model (Spike):** `gemini-3.1-pro-preview-custom-tools` for advanced quality checks and custom tool logic.
  - **Other Roles (Tom, Jerrys, Big Mamma):** `gemini-3.5-flash` for fast, cost-efficient execution.