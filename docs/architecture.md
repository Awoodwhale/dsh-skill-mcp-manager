# 架构说明

本文面向维护者，说明 `@awoodwhale/dsh-skill-mcp-manager` 的两端分层、存储结构、三层作用域与无损停用机制、MCP 连接挂载、界面槽位、写入守卫、多语言以及远程调用流程。

## 1. 两端分工与构建流程

| 运行端 | 源码 | 构建产物 | 运行位置 | 职责 |
|---|---|---|---|---|
| 宿主侧（host） | `src/index.ts`、`src/store.ts`、`src/sources.ts`、`src/plan.ts`、`src/skills.ts` | `lib/index.js` + `.d.ts` | DSH Node 进程 | 读写记录、按会话注册技能供应商、动态挂载 MCP 连接、注册写入守卫与 `skillMcpManager` 远程服务 |
| 客户端（client） | `src/client.ts`、`src/logos.ts` | `lib/client.js`（单文件 IIFE） | 浏览器（Web 应用） | 设置两页、左侧栏面板、对话页标签、输入框临时开关、插件详情页配置与顶部提示条 |

```mermaid
flowchart LR
  EP["src/endpoints.ts"] --> GR["scripts/generate-remote.mjs"]
  GR --> REM["src/remote.ts"]
  GR --> TYP["src/typert.ts"]
  SVG["assets/logos/*.svg"] --> GL["scripts/generate-logos.mjs"]
  GL --> LOGOS["src/logos.ts"]
  HOST["src/index.ts + 纯逻辑模块"] --> TSC["tsc"]
  TSC --> LIBIDX["lib/index.js + .d.ts"]
  CLI["src/client.ts"] --> ESB["esbuild --bundle"]
  REM --> ESB
  LOGOS --> ESB
  ESB --> LIBCLI["lib/client.js"]
```

- `src/endpoints.ts` 是远程接口的唯一来源，集中声明包名 `@awoodwhale/dsh-skill-mcp-manager`、服务名 `skillMcpManager`、通道 `/skill-mcp-manager` 与 20 个方法名。
- `src/remote.ts`、`src/typert.ts` 与 `src/logos.ts` 均为脚本生成产物，禁止手改；`npm test` 与 CI 会重新生成并逐字节核对。
- 宿主依赖加载机制：本插件仅将 `@deepseek-ai/cordis` 与 `react` 声明为 `peerDependencies`，并将 `yaml` 作为运行时依赖打包安装。对于 `@deepseek-ai/dsh-typert-protocol`、`@deepseek-ai/dsh-scope`、`@deepseek-ai/dsh-mcp-client`、`@deepseek-ai/schemastery`，插件通过 `hostModule()` 在运行时直接从宿主安装目录解析，并按 Schemastery 与 Standard Schema 协议手写 `Config` 校验对象，避免 pnpm 在 profile 目录中安装重复版本。
- 挂载配置通过 `package.json` 的 `dsh.bundle.patch` 指向 `cordis.patch.yml`，向 profile 插入单行 `skill-mcp-manager` loader 记录；`dsh.client` 声明了 Web 端注入依赖并由 client-modules 通过 `exports["./client"]` 下发 `lib/client.js`。

## 2. 存储结构与记录文件

所有配置集中保存在 `$DSH_HOME/dsh-skill-mcp-manager/`（主文件路径可通过 `storePath` 覆盖）：

- `store.json`：三层作用域配置、显示位置选项与每条会话的临时开关（当前结构版本 `STORE_VERSION = 3`）。
- `state.json`：加载心跳文件，记录加载时间、模块路径、插件版本、来源类型（本地或 npm）、存储路径与实时挂载数。
- `sessions/<会话 ID>/skills/`：会话级技能默认存放目录，在对应会话首次新建技能时按需创建。

```mermaid
flowchart TD
  ROOT["Store (version: 3)"] --> PREFS["prefs: 4 个可选入口开关"]
  ROOT --> G["global: Scope"]
  ROOT --> P["projects: { 项目根路径 -> Scope }"]
  ROOT --> S["sessions: { 会话 ID -> SessionScope }"]
  G --> SC["Scope: sources + mcpServers"]
  P --> SC
  S --> SSC["SessionScope: sources + mcpServers + temp"]
```

- `src/store.ts` 负责数据规范化：所有修改统一遵循「读取整份 -> 修改副本 -> 规范化校验 -> 整份写回」，拒绝损坏存储时的静默覆盖。
- `src/sources.ts` 维护 15 类内置编程工具技能目录表（支持环境变量重定向）、会话专属目录与用户手动添加的自定义绝对路径目录，按顺序赋予优先级排名。
- 写入守卫：宿主在 `apply()` 中通过 `ctx.effect` 注册全局 `ctx.tools.guard`（名称 `capabilities store guard`），由 `storeGuardReason` 拦截模型文件或命令工具改写 `store.json`。

## 3. 三层作用域与无损停用机制

宿主的技能注册表（`ctx.skills`）汇总所有 supplier 提供的候选并暴露给模型与斜杠菜单。插件在 `agent/created` 监听中通过 `agent.ctx.inject(['skills'], ...)` 在每条会话层注册一个供应商，统一规划并发布会话、项目、全局三组候选。

`src/plan.ts` 与 `src/sources.ts` 的开关判定规则：

1. 来源状态 `switchesOf` 将存储条目换算为 `groupOn`（整组总开关）、`forced`（整组关闭时单独开启的技能名单）、`enabled`（该来源是否输出任意技能）与 `disabled`（单独停用的技能名单）。
2. `withTemp` 将会话级单回合临时开关（`temp.onSkills` / `temp.offSkills`）叠加在持久记录之上，赋予最高优先级。
3. 展开顺序为「会话 -> 项目 -> 全局」，同一层内按来源列表从前到后排序；每个技能名称仅发布最先遇到的那一份副本，确保会话覆盖项目、项目覆盖全局。

### 高优先级同名占位的设计原因

当近层作用域停用某个技能时，需要同时从模型清单与斜杠菜单中彻底隐藏该技能，并且防止更远作用域或宿主自带目录读取器重新将其暴露出来，同时保持磁盘原文件零改动。

因此，插件为每个停用的技能名称在其所属层级发布一条同名不可调用占位（`disableModelInvocation: true`、`userInvocable: false`），并将占位排名置于其所属来源之前一位。对于宿主自带读取器会扫描的 DSH 与通用 Agent 目录，来源排名取对应读取器排名减一，占位排名取减二（依据 `SHIPPED_RANKS`：项目 DSH 100、项目 Agent 200、自定义 300、用户 DSH 400、用户 Agent 500、内置 600）。注册表按排名排序并按名称去重后，高优先级占位优先占住名称且不输出任何可见技能，从而无损屏蔽目标技能。

配置写入后，宿主立即使各层供应商缓存失效，变更即时生效。

## 4. MCP 连接挂载与工具统计

MCP 服务器配置按「会话 -> 项目 -> 全局」收集，同名服务器仅保留最近作用域的一份，并在会话运行上下文中通过宿主 `dsh-mcp-client` 动态挂载：

- 在 `agent/created` 监听器中执行 `attachAgent(agent)` 后会 `await mountsSettled(sessionId)`，等待首批连接与工具发布完成再继续首轮请求，保证新会话第一条消息即可使用所配工具。
- 变更配置时仅重连发生变化的服务器，其他会话与未变更连接保持不断开；`agent/disposed` 触发时自动卸载该会话全部挂载；`agent/turn-stopping` 触发时自动清空该会话的单回合临时开关 `temp`。
- 工具名称统计兼容 DSH 0.3 与 0.4：在 DSH `0.4.0` 中优先读取 `ctx.tools.registrations.getAll(scopeKey)` 并按 `mcp__<挂载名>__` 前缀过滤（在 PTC 代码执行预设下同样能完整列出工具），旧版宿主回退至 `ctx.tools.getAll(scopeKey)`。连接刚建立后的 4 秒内（`MCP_SETTLE_MS = 4000`），`mcpStatus` 返回 `pending: true` 供界面轮询刷新。
- 挂载名派生：`mountNameOf` 校验服务器名是否符合 `/^[A-Za-z0-9_-]{1,32}$/`，符合时原样使用，否则清洗为安全字符并拼接 6 位 FNV-1a 哈希后缀，最终工具名为 `mcp__<挂载名>__<工具名>`。

## 5. 界面槽位与多语言

| 界面位置 | 槽位名称 | 渲染组件与说明 |
|---|---|---|
| 设置左栏两项 | `settings.section`（order 23 与 24） | `ManagerPage`，以 `page` 属性区分「SKILL管理」与「MCP管理」 |
| 主页左侧栏图标 | `sidebar.panellist` + `main` | 两个可选图标，受 `prefs.sidebarSkills` / `prefs.sidebarMcp` 控制 |
| 对话页顶部标签 | `conversation.view` | 内嵌模式 `ManagerPage`（`data-embedded`），纵向分段展示会话、项目、全局三层，受 `prefs.tabSkills` / `prefs.tabMcp` 控制 |
| 输入框左下角按钮 | `conversation.input.left`（order 40） | `ComposerToggles`，显示「能力」及临时变更计数，管理单回合临时开关 |
| 插件详情页配置 | `plugins.bundle.config` | `PluginSettings`，集中管理 4 个可选显示入口开关 |
| 全局提示浮层 | `shell.overlay` | `NoticeHost`，使用宿主 `Toast` 展示操作结果 |

客户端在启动时先声明 `localePrefs` 再向 `ctx.locale` 注册中英文词条（`zh`、`en`）并订阅语言变化，界面切换语言后立即重绘而无需刷新。`syncShell(prefs)` 在显示位置开关变化时即时注册或注销对应槽位。

## 6. 远程调用与动态挂载选择

宿主侧 `CapabilitiesService` 继承 `TypertRemoteService` 并注册于服务名 `skillMcpManager`，客户端挂载 `RPC_REMOTE` 后优先通过 `ctx.get('remote:skillMcpManager')` 调用（兼容旧键名 `remote.skillMcpManager`）。所有调用设置 20 秒超时保护，写操作统一返回最新 `view()` 供界面直接刷新状态。

全部 MCP 连接均在运行时按会话动态挂载，因此同一台机器能够准确表达「仅在某个项目启用」「仅在当前会话启用」或「仅本回合临时关闭」，无需改写 profile 的静态 `cordis.patch.yml`。
