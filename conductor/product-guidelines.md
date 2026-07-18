# Product Guidelines

## Tone & Voice
**Playful & Thematic**
- Maintain the "Tom, Jerry & Big Mamma" household theme in documentation, log messages, and UI text.
- Use fun analogies (e.g., "Tom caught the mouse," "Spike is barking") to represent system states, making the autonomous process engaging without sacrificing clarity.

## UI Design Principles
**Minimalist & Terminal-like**
- The Flask Web Dashboard should prioritize a terminal-aesthetic: dark mode, monospace typography, and high-contrast status indicators.
- Focus strictly on functionality, presenting logs and task queues in a dense, developer-friendly format without unnecessary visual embellishments.

## Error Handling & Feedback
**Self-Healing & Auto-Fix**
- The system should prioritize self-healing. When errors occur (e.g., Spike detecting a failure), agents should attempt to auto-queue fixes and recover autonomously before surfacing alerts to the user.
- **Refactoring Goal:** As the system transitions from Claude Code to OpenCode/Gemini CLI, ensure error feedback loops are compatible with the new agents' capabilities and toolchains.