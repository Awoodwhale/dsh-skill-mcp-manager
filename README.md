<p align="center">
  <img src="docs/showcase/banner.png" alt="dsh-skill-mcp-manager：按全局、项目与会话三层管理 Skill 与 MCP" width="100%" />
</p>

<div align="center">

# dsh-skill-mcp-manager

**在 DeepSeek Harness（DSH）的全局、项目与会话三层作用域中，按需管理模型可见的 Skill 与 MCP 工具**

[English](./README_EN.md) · [更新日志](./CHANGELOG.md) · [架构说明](./docs/architecture.md) · [开发指南](./docs/development.md) · [配套插件](#配套插件推荐)

[![npm version](https://img.shields.io/npm/v/%40awoodwhale%2Fdsh-skill-mcp-manager?color=0f766e&label=npm)](https://www.npmjs.com/package/@awoodwhale/dsh-skill-mcp-manager)
[![CI](https://github.com/Awoodwhale/dsh-skill-mcp-manager/actions/workflows/ci.yml/badge.svg)](https://github.com/Awoodwhale/dsh-skill-mcp-manager/actions/workflows/ci.yml)
[![DSH](https://img.shields.io/badge/DSH-0.3%20%7C%200.4-0284c7)](./package.json)
[![Node.js](https://img.shields.io/badge/Node.js-24.22.3%2B-43853d)](./package.json)
[![License](https://img.shields.io/badge/License-Apache--2.0-blue)](./LICENSE)

<p align="center">
  <a href="#核心能力">核心能力</a> ·
  <a href="#工作原理">工作原理</a> ·
  <a href="#快速开始">快速开始</a> ·
  <a href="#界面与功能演示">界面与功能演示</a> ·
  <a href="#目录表与配置">目录表与配置</a> ·
  <a href="#配套插件推荐">配套插件推荐</a>
</p>

</div>

> [!TIP]
> 专注 **Skill 技能目录与 MCP 工具连接管理**；如果您还需要为不同工作区或会话定制 AI 身份与系统提示词人设，推荐搭配使用姐妹插件 [dsh-agent-persona](https://github.com/Awoodwhale/dsh-agent-persona)。

## 为什么需要 dsh-skill-mcp-manager

模型在每轮对话中都会接收一份技能目录与一批 MCP 工具声明。全量挂载容易挤占上下文窗口并引发工具误选，而不同项目、不同会话实际需要的能力差异很大。

`dsh-skill-mcp-manager` 将这份控制权交回可视化工作台：

1. 三层作用域分层控制：按 **全局 → 项目 → 会话** 分别启停技能与 MCP 服务器，并支持在对话输入框左下角进行 **单回合临时开关**。
2. 无损停用即时生效：关闭某个技能或来源后，供应商缓存与可选入口立即更新，无需刷新页面，磁盘上的技能原文件零改动。
3. 全面适配 DSH 0.3 与 0.4：自动兼容 DSH 0.4.0 原生与 PTC 代码执行预设下的 MCP 工具统计，支持中英文界面即时切换。

## 核心能力

<p align="center">
  <img src="docs/showcase/features.png" alt="dsh-skill-mcp-manager 核心能力全景" width="100%" />
</p>

| 能力维度 | 说明 |
|---|---|
| **15 类 Agent 目录自动发现** | 内置 DSH、通用 Agent、Claude Code、Codex、Gemini CLI、Cursor、GitHub Copilot、OpenCode、Windsurf、Trae、Qoder、Roo Code、CodeBuddy、WorkBuddy、OpenClaw 共 15 类来源，自动发现已存在目录并支持手动挂载任意绝对路径 |
| **整组停用与单项单独开启** | 支持整组开关来源、逐项开关技能；整组停用后仍可单独开启其中某几个技能（标记为「单独开启」） |
| **技能完整生命周期管理** | 支持新建目录形态（`<名称>/SKILL.md`）或单文件（`<名称>.md`）技能、在线编辑 frontmatter 与正文、改名自动迁移整目录资源及删除确认 |
| **双传输 MCP 服务器管理** | 支持本地进程（`stdio`）与远程 HTTP（`streamable-http`），可视化逐行配置参数、环境变量与请求头，支持中文与任意长度名称并自动派生安全挂载名 |
| **单回合临时开关与模型视角核对** | 输入框左下角 **能力** 弹层支持按来源整组或单项增减当前回合能力，回答结束自动清空；**核对模型视角** 可即时演算当前作用域模型可见清单 |
| **多入口自由显隐与写入守卫** | 设置左栏两页、主页侧边栏两图标、对话页顶部两标签与插件详情页统一联动；内置 `tools.guard` 拦截模型工具篡改 `store.json` |

## 工作原理

<p align="center">
  <img src="docs/showcase/scopes.png" alt="三层作用域覆盖与无损停用机制" width="100%" />
</p>

### 作用域优先级

```
单回合临时开关（发完复原）  >  会话作用域  >  项目作用域  >  全局作用域
```

- 同名技能或同名 MCP 服务器在多层出现时，由最近一层决定；同一层内排在前面的来源优先于后面的来源。
- 在近层停用某技能后，该名称在当前作用域整体隐藏，不会由更远层级重新带回。
- 会话层展示人类可读的会话标题，无标题时显示 `未命名会话(session-…)`，避免裸会话 ID 干扰识别。

### 无损停用原理

停用技能或来源时，插件仅更新自身的 `store.json`，绝不写入、移动或删除磁盘上的技能原文件。

对于被停用的技能名称，插件会在其所属层级发布一条同名且关闭调用开关的不可调用占位（排名高于该来源以及宿主自带目录读取器）。宿主注册表先按排名排序再按名称去重，因此该技能会同步从模型清单与斜杠菜单中消失；删除记录即可立即恢复原状。详细设计见 [docs/architecture.md](./docs/architecture.md)。

## 快速开始

### 环境要求

- Node.js `>=24.22.3`
- DeepSeek Harness（DSH）`^0.3.0-rc.2 || ^0.4.0-rc.1`（DSH 0.2.x 请继续使用 0.1.x 版本）

### 安装、升级与卸载

```bash
# 安装到 web profile（建议显式指定确切版本号）
dsh plugin --profile web add @awoodwhale/dsh-skill-mcp-manager@0.3.0

# 升级到指定版本
dsh plugin --profile web add @awoodwhale/dsh-skill-mcp-manager@<版本号>

# 卸载（store.json 记录与磁盘技能文件均保持原样）
dsh plugin --profile web remove @awoodwhale/dsh-skill-mcp-manager
```

> [!IMPORTANT]
> 请显式带上版本号安装，避免 pnpm 的 `minimumReleaseAge` 策略跳过刚发布的新版本并装回旧版。也可以使用仓库自带脚本安装（会自动附带当前仓库版本号）：
> - 发布包安装：`bash scripts/install.sh`（指定 profile：`bash scripts/install.sh <profile>`）
> - 本地源码安装：`bash scripts/install.sh web .`

通过命令行安装后重启一次 `dsh web`（在 Web 插件市场页面直接点击安装则即时生效），设置左栏会出现 **SKILL管理** 与 **MCP管理** 两项。查看加载心跳：

```bash
cat ~/.dsh/dsh-skill-mcp-manager/state.json
```

## 界面与功能演示

### 常用操作速查

| 使用场景 | 操作方式 |
|---|---|
| 停用某个工具的全部技能 | 在 **SKILL管理** 找到对应来源卡片，点击右上角 **整组停用** |
| 整组停用后单独启用某技能 | 直接打开该技能行开关，该行显示「单独开启」 |
| 为当前项目或单条会话新增专属技能 | 切到 **项目技能** 或 **会话技能** 标签，选定目标后点击 **新建技能** |
| 挂载表外自定义目录 | 点击 **添加目录** 输入绝对路径，不需要时可在该来源卡片上移除 |
| 检查模型此刻真正可见的技能清单 | 点击 **核对模型视角** |
| 添加本地或远程 MCP 服务器 | 在 **MCP管理** 点击 **添加服务器**，选择本地进程或 HTTP |
| 仅本次发送临时增减技能或 MCP | 点击对话框左下角 **能力** 按钮，回答结束后自动复原 |
| 控制左侧栏图标或对话页标签显隐 | 点击页头 **入口** 按钮，或在 **插件 → dsh-skill-mcp-manager** 详情页切换 |

### 技能管理页（按来源分组）

![技能管理页：按来源分组的技能列表](docs/images/skills-page.png)

### 核对模型视角

![核对模型视角：模型此刻可见的技能清单](docs/images/catalog.png)

### 对话框左下角「能力」临时开关

![对话框左下角能力临时开关弹层](docs/images/composer-sheet.png)

### MCP 服务器编辑器与会话选择器

![MCP 服务器编辑器与右侧挂载参数预览](docs/images/mcp-editor.png)

<details>
<summary>查看更多界面截图：会话选择器</summary>

![会话选择器：按标题与目录筛选](docs/images/session-picker.png)

</details>

## 目录表与配置

### 内置 15 类 Agent 技能目录

设了对应环境变量时以环境变量优先；`<项目根>` 为会话工作目录向上查找到的最近 `.git` 根目录：

| 来源 | 全局目录 | 环境变量 | 项目目录 |
|---|---|---|---|
| DSH（默认开启） | `$DSH_HOME/skills` | `DSH_HOME` | `<项目根>/.dsh/skills` |
| 通用 Agent（默认开启） | `~/.agents/skills` | `DSH_AGENTS_HOME` | `<项目根>/.agents/skills` |
| Claude Code | `~/.claude/skills` | `DSH_CLAUDE_HOME` | `<项目根>/.claude/skills` |
| Codex | `~/.codex/skills` | `DSH_CODEX_HOME` | `<项目根>/.codex/skills` |
| Gemini CLI | `~/.gemini/skills` | `DSH_GEMINI_HOME` | `<项目根>/.gemini/skills` |
| Cursor | `~/.cursor/skills` | `DSH_CURSOR_HOME` | `<项目根>/.cursor/skills` |
| GitHub Copilot | `~/.copilot/skills` | `DSH_COPILOT_HOME` | `<项目根>/.github/skills` |
| OpenCode | `~/.config/opencode/skills` | `DSH_OPENCODE_HOME` | `<项目根>/.opencode/skills` |
| Windsurf | `~/.codeium/windsurf/skills` | — | `<项目根>/.windsurf/skills` |
| Trae | `~/.trae/skills` | — | `<项目根>/.trae/skills` |
| Qoder | `~/.qoder/skills` | — | `<项目根>/.qoder/skills` |
| Roo Code | `~/.roo/skills` | — | `<项目根>/.roo/skills` |
| CodeBuddy | `~/.codebuddy/skills` | — | `<项目根>/.codebuddy/skills` |
| WorkBuddy | `~/.workbuddy/skills` | — | `<项目根>/.workbuddy/skills` |
| OpenClaw | `~/.openclaw/skills` | — | — |

- 本机不存在的目录默认不展示（DSH 一行始终展示以便新建首个技能）；已配置但后续被删除的目录会保留并提示目录不存在。
- 会话级专属目录固定为 `$DSH_HOME/dsh-skill-mcp-manager/sessions/<会话 ID>/skills`，首次新建会话技能时自动创建。
- 技能支持目录形态 `<名称>/SKILL.md` 与单文件 `<名称>.md`，frontmatter 包含 `name`（小写字母、数字、连字符）与 `description`。

### MCP 服务器挂载与工具命名

| 字段 | 说明 |
|---|---|
| 名称 | 任意显示名称（支持中文、空格与长名称）；非 ASCII 标识符自动经 `mountNameOf` 清洗并追加 6 位稳定哈希作为挂载名（如 `server-80d688`） |
| 传输方式 | 本地进程（`stdio`，底层进程生命周期由宿主管理，插件负责作用域内连接与断开）或远程 HTTP（`streamable-http`） |
| 参数、环境变量与请求头 | 逐行填写键与值，值原样保留（包含 `==` 与空格）；编辑器右侧实时预览挂载参数与工具前缀 `mcp__<挂载名>__<工具名>` |

> [!NOTE]
> 在 DSH `0.4.0` 中，工具统计优先读取 `ctx.tools.registrations.getAll(scope)`，在原生与 PTC（代码执行）预设下均可准确显示已挂载的 `mcp__<挂载名>__*` 工具。会话尚未开始对话时卡片显示「会话未激活」，发送首条消息激活后自动连接并等待首批工具注册完成。

### 存储目录与插件配置项

所有配置统一保存在 `$DSH_HOME/dsh-skill-mcp-manager/`（`store.json` 为 version 3 主记录，`state.json` 为加载心跳，`sessions/` 为会话技能目录），宿主通过 `tools.guard` 阻止模型文件工具改写 `store.json`。

可在 profile 的 `cordis.patch.yml` 中按需覆盖以下可选配置：

| 配置键 | 默认值 | 说明 |
|---|---|---|
| `storePath` | 空（默认 `$DSH_HOME/dsh-skill-mcp-manager/store.json`） | 自定义记录文件路径 |
| `mount` | `true` | 设为 `false` 时仅作为配置编辑器运行，不挂载技能供应商与 MCP 连接 |

## 配套插件推荐

<p align="center">
  <img src="docs/showcase/ecosystem.png" alt="DeepSeek Harness 插件协同搭配：dsh-agent-persona 与 dsh-skill-mcp-manager" width="100%" />
</p>

这两款插件专为 DeepSeek Harness 协同设计，职责清晰互补、配置互不冲突：

| 您的需求 | 推荐插件 | 核心解决的问题 |
|---|---|---|
| 管理本地 Skill 目录与 MCP Server 启停 | **[dsh-skill-mcp-manager](https://github.com/Awoodwhale/dsh-skill-mcp-manager)**（本项目） | 在全局、项目、会话三层控制模型可见的 15 类工具技能目录与 MCP 连接，并提供输入框单回合临时开关 |
| 管理 AI 身份、说话风格与工作区行为规范 | **[dsh-agent-persona](https://github.com/Awoodwhale/dsh-agent-persona)** | 按工作区与会话分发系统提示词人设，支持版本历史与 AI 调优 |

如果希望同时管理「AI 的技能和 MCP 工具」与「AI 的人设规范」，推荐在同一个 profile 中一并安装：

```bash
dsh plugin --profile web add @awoodwhale/dsh-skill-mcp-manager@0.3.0
dsh plugin --profile web add dsh-agent-persona@0.4.0
```

## 本地开发与验证

```bash
npm install
npm run build        # 生成远程描述符与图标模块 -> 编译宿主 -> 打包浏览器客户端
npm run typecheck    # 校验两份 TypeScript 配置
npm test             # 运行五个测试套件与两份生成产物一致校验
```

仓库附带零依赖 MCP stdio 测试服务 `test/fixture/mcp-server.mjs`（提供 `echo` 与 `add` 工具），便于本地快速联调。更多开发说明见 [docs/development.md](./docs/development.md)、[docs/architecture.md](./docs/architecture.md) 与 [docs/README.md](./docs/README.md)。

## 开源协议

基于 [Apache License 2.0](./LICENSE) 开源。

`assets/logos/` 中的品牌单色图标来自 [Simple Icons](https://simpleicons.org/)（CC0 1.0 授权），各商标归原权利人所有，仅用于在界面上标识对应工具目录来源。
