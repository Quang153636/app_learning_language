# Shared Skills migration

The workspace-root `.agents/skills/` is the shared Skills source for `FE/` and `BE/be-db/`. Resolve it from the workspace root; a command run inside `FE/` needs `../.agents/skills/`, and one run inside `BE/be-db/` needs `../../.agents/skills/`. The original 17 `SKILL.md` files and 203 files in total matched the former `FE/.agents/skills/` tree by relative path and SHA-256 before cleanup. Two dependency skills were then added, giving 19 `SKILL.md` files at the root.

## Compatibility evidence (2026-12-17)

- Windows Python Launcher: `py -3.12` reported Python 3.12.10. Use `py -3.12 -B` for UI UX Pro Max scripts on this machine; `python` and `python3` may resolve to Windows App Aliases.
- UI UX Pro Max: all 15 Python files under `scripts/` parsed with Python 3.12 AST. `validate_data.py` exited 0 and validated 12 domain files, 22 stack files, and `ui-reasoning.csv`. `search.py` returned one UX result for `accessible mobile form` and one Flutter result for `StatelessWidget`. Its design-system JSON mode returned a design system with no persistence when `--persist` was omitted. These are smoke checks, not a full test suite.
- Codex automatically exposed 13 of the 17 workspace skills in the review session. `grill-me`, `grill-with-docs`, `handoff`, and `to-spec` have `disable-model-invocation: true`; keep that upstream setting. Their files remain readable even when absent from the automatic skill list.
- `grill-me` calls `grilling`; `grill-with-docs` calls `grilling` and `domain-modeling`. Both dependencies were installed unchanged from the [official mattpocock/skills repository](https://github.com/mattpocock/skills) at commit `0cf239c83ccd814b53e8d526dd7bef0e9a49aca3`. `grilling` contains `SKILL.md` and `agents/openai.yaml`; `domain-modeling` also contains `ADR-FORMAT.md` and `GLOSSARY-FORMAT.md`. The two caller skills remain unchanged and their named dependencies now resolve.
- `banner-design` is discoverable but its full workflow needs unavailable `frontend-design`, `ai-artist`, `ai-multimodal`, `chrome-devtools`, and `assets-organizing` skills and `.claude/skills/...` scripts. Its local banner size reference remains readable. `design` also contains examples using `~/.claude/skills/design/...`; use the installed workspace-root paths when a matching local script exists, and verify other dependencies for the selected branch.

## Git and cleanup gate

The workspace-root `skills-lock.json` is the sole Skills manifest. It preserves the ten prior Matt Pocock source commits and installer hashes, pins the two new dependencies to their official commit, and records the seven other folders as copies from the tracked FE tree without inventing an upstream source. Each folder has a deterministic `treeSha256` and file count for the files intended for Git. The original `FE/skills-lock.json` was moved to this root location. The Matt Pocock MIT license is retained at `.agents/LICENSE-mattpocock.txt`; `ui-styling` retains its own `LICENSE.txt`. The root `.gitignore` excludes skill `__pycache__` and Python bytecode. Git index tracking is the restoration mechanism; a committed snapshot will make it durable for other clones.

## Cleanup completed

After verifying all 203 original files against the FE copy, the two new dependency folders against the official checkout, and 206 intended root skill files in the Git index, the duplicate `FE/.agents/skills/` directory was removed. Git stages deletion of its 200 tracked files; three ignored Python bytecode files were removed separately. Historical audit evidence may continue to mention the old FE location. `banner-design` dependencies remain pending.

The staged root files can be restored into the working tree from the index with `git restore --worktree -- .agents/skills`. The old FE copy can be restored from the current commit with `git restore --source=HEAD --staged --worktree -- FE/.agents/skills` if the migration needs to be reversed before commit. No commit or push was made.
