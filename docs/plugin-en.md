# SKILL and MCP Manager

This plugin manages which skills and MCP servers are visible to the model across global, project, and session scopes. Settings provides dedicated **SKILL manager** and **MCP manager** pages, paired with optional sidebar icons, conversation tabs, and a per-turn pill button in the composer. Optional entry points can be toggled at runtime under **Places** or on this plugin detail page.

## Three scopes

| Scope | Coverage | Record path |
|---|---|---|
| Global | Every conversation on this machine | `global` |
| Project | Every conversation under the same project root | `projects[project root]` |
| Session | Only the selected conversation | `sessions[session id]` |

When the same skill or MCP server name appears in multiple scopes, the nearer scope wins (`session > project > global`). Disabling a name in a nearer scope hides it across that scope without falling back to farther layers.

## Skill management

Skills are grouped by local agent directory across 15 built-in sources (DSH, Shared Agent, Claude Code, Codex, Gemini CLI, Cursor, GitHub Copilot, OpenCode, Windsurf, Trae, Qoder, Roo Code, CodeBuddy, WorkBuddy, and OpenClaw), with automatic discovery of existing directories plus support for custom absolute directory paths.

- Toggle an entire source group or individual skills; individual skills can still be turned on inside a disabled group.
- Create directory-based (`<name>/SKILL.md`) or single-file (`<name>.md`) skills, edit metadata and body in place, rename with full directory move, and delete with explicit confirmation.
- Disabling never modifies files on disk: it publishes a higher-ranked non-invocable placeholder of the same name so both the model catalog and slash menu hide it consistently.

## MCP server management

MCP servers follow the same three-layer scope precedence and support both local process (`stdio`) and remote HTTP (`streamable-http`) transports. The plugin mounts and detaches connections per scope while the host manages `stdio` process lifecycles. Active sessions connect upon saving and list connected tools as `mcp__<mountName>__<toolName>` across both standard and PTC presets on DSH 0.4.0; inactive sessions show `Session not started` until the first message activates the agent.

## Per-turn temporary switches

The **Abilities** button at the bottom left of the composer applies only to the next message in the current conversation, overriding project and global settings, and resets automatically when the turn finishes.

## Storage and companion plugin

- All preferences and configurations live in `~/.dsh/dsh-skill-mcp-manager/store.json`, protected by a host write guard against model tool edits.
- For managing workspace- and session-scoped system prompt personas alongside your skills and MCP tools, pair this plugin with [dsh-agent-persona](https://github.com/Awoodwhale/dsh-agent-persona).
