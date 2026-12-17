# Workspace agent instructions

## Shared skills

The workspace root is `app_learning_language`. Its `.agents/skills/<name>/SKILL.md` is the single Skills source for work in both `FE/` and `BE/be-db/`. Resolve paths from the workspace root, regardless of the current working directory: from `FE/` use `../.agents/skills/`; from `BE/be-db/` use `../../.agents/skills/`. Read the selected SKILL.md and its relevant references before applying it. Keep upstream skill files intact.

Use only skills relevant to the task. `disable-model-invocation: true` skills are not automatically selected; their files can be inspected when explicitly requested. Check [SKILLS_MIGRATION.md](SKILLS_MIGRATION.md) for current runtime and dependency limits before invoking a skill script.

## Scoped instructions

Follow `FE/AGENTS.md` for Flutter, product UI, Design System, and FE workflow. Follow `BE/be-db/AGENTS.md` for NestJS and BE workflow. Those instructions add to this shared Skills location; they do not change it.
