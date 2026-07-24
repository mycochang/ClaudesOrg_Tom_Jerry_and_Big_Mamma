
<!-- BIG-MAMMA-TASK-INSTRUCTIONS -->
## Task Queue System (Big Mamma)

This project uses an autonomous task queue system. When asked to create, populate,
or update TASKS.md, follow these rules precisely.

### TASKS.md Format

```
# House Task Queue

Tasks are processed top-to-bottom.
- `[ ]` = pending
- `[!]` = in progress (do not edit)
- `[q]` = ready for QA (do not edit)
- `[x]` = done
- `[-]` = failed

## Mamma Instructions

<Write project context here — see section below>

__________________________________________________________________________

[ ] First task
[ ] Second task
```

### Writing Tasks

- One task per line, prefixed with `[ ] `
- Tasks are executed **sequentially top-to-bottom** by an autonomous House worker (Tom)
  that has no memory between tasks — each task is a fresh `house -p` invocation
- Each task MUST be **self-contained**: include enough context that a fresh House
  instance can complete it without knowing what came before
- Reference specific file paths, function names, or patterns when possible
- Avoid vague tasks like "refactor the code" — be precise about what to change and where
- Order tasks so dependencies come first (e.g., "create the util" before "use the util")
- Keep tasks atomic — one clear objective per task. If a task has "and" in it,
  consider splitting it into two tasks
- A parallel worker (Jerry) may pick up independent tasks concurrently — tasks that
  touch different files/features can run in parallel automatically

### Writing Mamma Instructions

The `## Mamma Instructions` section is **critical** — Big Mamma reads it before every
delegation decision. Write it as plain text (not HTML comments) between the heading
and the separator line. Include:

- **Project type & tech stack** (e.g., "Next.js 14 app with Python FastAPI backend")
- **Directory structure** (e.g., "frontend in /app, API in /server, shared types in /types")
- **Key conventions** (e.g., "use Zustand for state, all API routes in /server/routes")
- **Dependency order** (e.g., "database migrations must run before seed tasks")
- **Files that should NOT be touched** (e.g., "do not modify /config/production.yml")
- **Testing expectations** (e.g., "every new component needs a test in __tests__/")

Example:
```
## Mamma Instructions

React 18 + TypeScript frontend with Express backend. Frontend in /src, backend in /api.
Styling uses Tailwind CSS — no CSS modules. State management with Zustand stores in /src/stores.
API client is auto-generated from OpenAPI spec — do not edit /src/api/generated/.
Tests use Vitest — run with `pnpm test`. Every new utility needs a test.
Database is PostgreSQL with Drizzle ORM — migrations in /api/drizzle/.
```

Big Mamma uses this context to decide which tasks can safely run in parallel
and to give Jerry workers the right context when they edit files.
<!-- END-BIG-MAMMA-TASK-INSTRUCTIONS -->
