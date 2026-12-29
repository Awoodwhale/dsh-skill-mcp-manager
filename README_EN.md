<p align="center">
  <img src="docs/showcase/banner.png" alt="dsh-skill-mcp-manager: manage Skills and MCP across global, project, and session scopes" width="100%" />
</p>

<div align="center">

# dsh-skill-mcp-manager

**Control which Skills and MCP tools the model sees across global, project, and session scopes in DeepSeek Harness (DSH)**

[简体中文](./README.md) · [Changelog](./CHANGELOG.md) · [Architecture](./docs/architecture.md) · [Development](./docs/development.md) · [Companion Plugin](#companion-plugin)

[![npm version](https://img.shields.io/npm/v/%40awoodwhale%2Fdsh-skill-mcp-manager?color=0f766e&label=npm)](https://www.npmjs.com/package/@awoodwhale/dsh-skill-mcp-manager)
[![CI](https://github.com/Awoodwhale/dsh-skill-mcp-manager/actions/workflows/ci.yml/badge.svg)](https://github.com/Awoodwhale/dsh-skill-mcp-manager/actions/workflows/ci.yml)
[![DSH](https://img.shields.io/badge/DSH-0.3%20%7C%200.4-0284c7)](./package.json)
[![Node.js](https://img.shields.io/badge/Node.js-24.22.3%2B-43853d)](./package.json)
[![License](https://img.shields.io/badge/License-Apache--2.0-blue)](./LICENSE)

<p align="center">
  <a href="#key-features">Key Features</a> ·
  <a href="#how-it-works">How It Works</a> ·
  <a href="#quick-start">Quick Start</a> ·
  <a href="#ui-walkthrough">UI Walkthrough</a> ·
  <a href="#directories--configuration">Directories & Configuration</a> ·
  <a href="#companion-plugin">Companion Plugin</a>
</p>

</div>

> [!TIP]
> Focused on **Skill directories and MCP server management**. If you also want workspace- and session-scoped system prompt personas for your AI, pair it with [dsh-agent-persona](https://github.com/Awoodwhale/dsh-agent-persona).

## Why dsh-skill-mcp-manager

Every model turn loads a skill catalog and a set of MCP tools. Loading everything consumes context and degrades tool choice, while different projects and sessions require very different capabilities.

`dsh-skill-mcp-manager` puts that control into a dedicated visual workbench:

1. Three-layer scope hierarchy: toggle skills and MCP servers independently at **global → project → session** scope, plus **per-turn temporary overrides** in the composer.
2. Non-destructive and instant: saving immediately invalidates skill provider caches, reconciles changed MCP mounts, and syncs optional UI entry points without reloading the page or touching a single skill file on disk.
3. Ready for DSH 0.3 and 0.4: supports MCP tool discovery on both standard and PTC presets in DSH 0.4.0, with instant Chinese/English locale switching.

## Key Features

<p align="center">
  <img src="docs/showcase/features.png" alt="dsh-skill-mcp-manager core capabilities" width="100%" />
</p>

| Capability | Summary |
|---|---|
| **15 Built-in Agent Sources** | Auto-discovers local skill directories across DSH, Shared Agent, Claude Code, Codex, Gemini CLI, Cursor, GitHub Copilot, OpenCode, Windsurf, Trae, Qoder, Roo Code, CodeBuddy, WorkBuddy, and OpenClaw, plus arbitrary custom directories |
| **Group & Individual Toggles** | Disable entire sources or individual skills, and selectively switch single skills back on inside a disabled source (`Switched on`) |
| **Full Skill Authoring** | Create directory (`<name>/SKILL.md`) or single-file (`<name>.md`) skills, edit metadata and body in place, rename with full directory relocation, and delete with confirmation |
| **Dual-Transport MCP Servers** | Configure local process (`stdio`) and remote HTTP (`streamable-http`) servers with key-value env/header editors and automatic safe mount-name derivation for any display name |
| **Per-Turn Overrides & Model View** | Use the composer **Abilities** pill for one-turn adjustments that auto-reset when the turn stops, and click **Check the model view** to inspect what the model actually receives |
| **Optional Surfaces & Store Guard** | Toggle sidebar icons and conversation tabs from the header **Places** sheet or Plugins detail page; protects `store.json` with `tools.guard` |

## How It Works

<p align="center">
  <img src="docs/showcase/scopes.png" alt="Three-layer scopes and non-destructive disabling mechanism" width="100%" />
</p>

### Scope Precedence

```
Per-turn override (resets after turn)  >  Session scope  >  Project scope  >  Global scope
```

- When a skill or MCP server name exists in multiple scopes, the nearest layer wins; within one scope, earlier sources take precedence over later ones.
- Disabling a name in a nearer scope hides it across that scope without falling back to farther scopes.
- Sessions are presented by their human-readable title, or `Unnamed session (session-…)` when untitled.

### Non-Destructive Disabling

Disabling a skill never edits, moves, or deletes files on disk. Instead, the plugin publishes a same-named non-invocable placeholder ranked ahead of its source (and ahead of DSH's shipped directory readers). Because the host skill registry sorts by rank and deduplicates by name, the skill disappears from both the model catalog and the slash menu at once. See [docs/architecture.md](./docs/architecture.md) for architecture details.

## Quick Start

### Requirements

- Node.js `>=24.22.3`
- DeepSeek Harness (DSH) `^0.3.0-rc.2 || ^0.4.0-rc.1` (use the 0.1.x release line on DSH 0.2.x)

### Install, Upgrade, and Remove

```bash
# Install into the web profile (pin an exact version)
dsh plugin --profile web add @awoodwhale/dsh-skill-mcp-manager@0.3.0

# Upgrade to a specific version
dsh plugin --profile web add @awoodwhale/dsh-skill-mcp-manager@<version>

# Uninstall (store.json and local skill files remain intact)
dsh plugin --profile web remove @awoodwhale/dsh-skill-mcp-manager
```

> [!IMPORTANT]
> Pin the exact version so pnpm's `minimumReleaseAge` policy does not skip a fresh release. You can also run `bash scripts/install.sh` (published package pinned to this checkout's version), `bash scripts/install.sh <profile>`, or `bash scripts/install.sh web .` for local development.

Restart `dsh web` once after CLI installation (installing from the Plugins page takes effect immediately). Settings will show **SKILL manager** and **MCP manager**. Verify load status via:

```bash
cat ~/.dsh/dsh-skill-mcp-manager/state.json
```

## UI Walkthrough

### Common Tasks

| Goal | Action |
|---|---|
| Disable every skill from one agent | Click **Disable all** on that source card in **SKILL manager** |
| Turn one skill on inside a disabled group | Flip that skill's switch; the row shows `Switched on` |
| Add a skill for one project or session | Switch to **Project skills** or **Session skills**, choose the target, and click **New skill** |
| Mount an extra skill directory | Click **Add directory** and enter an absolute path |
| Inspect the effective model catalog | Click **Check the model view** |
| Add a local or HTTP MCP server | Open **MCP manager**, click **Add server**, and choose `stdio` or HTTP |
| Temporarily adjust skills/MCP for one turn | Click the **Abilities** pill at the bottom left of the composer |
| Toggle sidebar icons or conversation tabs | Use **Places** in the page header or the Plugins detail page |

![Skill manager grouped by agent source](docs/images/skills-page.png)

![Check the model view](docs/images/catalog.png)

![Composer Abilities temporary overrides sheet](docs/images/composer-sheet.png)

![MCP server editor with mount preview](docs/images/mcp-editor.png)

<details>
<summary>More screenshots: session picker</summary>

![Session picker ordered by title and directory](docs/images/session-picker.png)

</details>

## Directories & Configuration

### Built-in 15 Agent Skill Directories

Environment variables override default paths when set; `<project root>` is the nearest ancestor containing `.git`:

| Source | Global Directory | Environment Variable | Project Directory |
|---|---|---|---|
| DSH (enabled by default) | `$DSH_HOME/skills` | `DSH_HOME` | `<project root>/.dsh/skills` |
| Shared Agent (enabled by default) | `~/.agents/skills` | `DSH_AGENTS_HOME` | `<project root>/.agents/skills` |
| Claude Code | `~/.claude/skills` | `DSH_CLAUDE_HOME` | `<project root>/.claude/skills` |
| Codex | `~/.codex/skills` | `DSH_CODEX_HOME` | `<project root>/.codex/skills` |
| Gemini CLI | `~/.gemini/skills` | `DSH_GEMINI_HOME` | `<project root>/.gemini/skills` |
| Cursor | `~/.cursor/skills` | `DSH_CURSOR_HOME` | `<project root>/.cursor/skills` |
| GitHub Copilot | `~/.copilot/skills` | `DSH_COPILOT_HOME` | `<project root>/.github/skills` |
| OpenCode | `~/.config/opencode/skills` | `DSH_OPENCODE_HOME` | `<project root>/.opencode/skills` |
| Windsurf | `~/.codeium/windsurf/skills` | — | `<project root>/.windsurf/skills` |
| Trae | `~/.trae/skills` | — | `<project root>/.trae/skills` |
| Qoder | `~/.qoder/skills` | — | `<project root>/.qoder/skills` |
| Roo Code | `~/.roo/skills` | — | `<project root>/.roo/skills` |
| CodeBuddy | `~/.codebuddy/skills` | — | `<project root>/.codebuddy/skills` |
| WorkBuddy | `~/.workbuddy/skills` | — | `<project root>/.workbuddy/skills` |
| OpenClaw | `~/.openclaw/skills` | — | — |

Session-scoped skills live in `$DSH_HOME/dsh-skill-mcp-manager/sessions/<session id>/skills` (created on first write).

### MCP Mounting and Tool Discovery

- Display names accept any characters (including Chinese, spaces, and long names). Non-ASCII names are folded by `mountNameOf` with a stable 6-char hash suffix, producing tools prefixed with `mcp__<mountName>__<toolName>`.
- The host manages `stdio` process lifecycles while the plugin mounts and detaches connections per scope. On DSH `0.4.0`, tool names prefer `ctx.tools.registrations.getAll(scope)` so both standard and PTC presets report connected MCP tools accurately. Inactive sessions display `Session not started` until the first message activates the agent.

### Storage and Plugin Options

All records live in `$DSH_HOME/dsh-skill-mcp-manager/` (`store.json` v3, `state.json` load heartbeat, and `sessions/`), protected against model writes via `tools.guard`. Optional profile config keys in `cordis.patch.yml`:

| Key | Default | Description |
|---|---|---|
| `storePath` | empty (`$DSH_HOME/dsh-skill-mcp-manager/store.json`) | Custom path for the store record |
| `mount` | `true` | Set to `false` to run as an editor only without mounting skill providers or MCP connections |

## Companion Plugin

<p align="center">
  <img src="docs/showcase/ecosystem.png" alt="DeepSeek Harness plugin pairing: dsh-agent-persona and dsh-skill-mcp-manager" width="100%" />
</p>

Both plugins are designed to work hand in hand inside DeepSeek Harness:

| What You Need | Recommended Plugin | What It Manages |
|---|---|---|
| Control local Skill directories and MCP servers | **[dsh-skill-mcp-manager](https://github.com/Awoodwhale/dsh-skill-mcp-manager)** (this project) | 15 local agent skill directories and MCP servers across global, project, and session scopes plus per-turn composer switches |
| Control AI identity, tone, and per-workspace rules | **[dsh-agent-persona](https://github.com/Awoodwhale/dsh-agent-persona)** | Scoped system prompt personas with version history and AI tuning |

Install both into the same profile for a complete workspace setup:

```bash
dsh plugin --profile web add @awoodwhale/dsh-skill-mcp-manager@0.3.0
dsh plugin --profile web add dsh-agent-persona@0.4.0
```

## Development

```bash
npm install
npm run build        # generate remote descriptors & logos -> compile host -> bundle browser half
npm run typecheck    # runs both TypeScript configs
npm test             # runs all 5 test suites + generated artifact checks
```

Use `test/fixture/mcp-server.mjs` (a dependency-free stdio MCP server providing `echo` and `add`) to exercise the full MCP path locally. See [docs/development.md](./docs/development.md), [docs/architecture.md](./docs/architecture.md), and [docs/README.md](./docs/README.md).

## License

Licensed under [Apache License 2.0](./LICENSE).

Brand marks in `assets/logos/` come from [Simple Icons](https://simpleicons.org/) (CC0 1.0) and belong to their respective owners; they are used solely to identify local skill directories in the UI.
