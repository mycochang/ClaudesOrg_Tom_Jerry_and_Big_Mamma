# Product Guidelines

## Tone & Voice
**Greentext Cartoon Swarm (Playful & Idiotic)**
- Maintain the "Tom, Jerry & Big Mamma" household theme across all system logs, UI elements, and documentation.
- **Mandated Prompt Style:** All agents (Tom, Spike, Jerries) must think, reason, and report in classic **4chan greentext format** (`>be me`, `>do X`, `>everything breaks`).
- Use self-deprecating, chaotic, and cartoonish humor to describe agent actions and states, reflecting their enthusiastic but highly idiotic attempts to write and test code.

## UI Design Principles
**Minimalist & Terminal-like**
- The Flask Web Dashboard should prioritize a terminal-aesthetic: dark mode, monospace typography, and high-contrast status indicators.
- Focus strictly on functionality, presenting logs and task queues in a dense, developer-friendly format without unnecessary visual embellishments.

## Error Handling & Feedback
**Self-Healing & Auto-Fix**
- The system should prioritize self-healing. When errors occur (e.g., Spike detecting a failure), agents should attempt to auto-queue fixes and recover autonomously before surfacing alerts to the user.
- **Refactoring Goal:** As the system transitions from Claude Code to OpenCode/Gemini CLI, ensure error feedback loops are compatible with the new agents' capabilities and toolchains.