# dsh-skill-mcp-manager 开发指南

本仓库是 DeepSeek Harness（DSH）插件 `@awoodwhale/dsh-skill-mcp-manager` 的源码工程，用于在全局、项目与会话三层作用域下管理本机多工具 Skill 目录与 MCP Server 连接，并提供对话输入框单回合临时开关。

## 目录结构

- `src/index.ts`：宿主侧 Cordis 插件，负责记录文件管理、技能供应商注册、按会话挂载 MCP 连接、`store.json` 写入守卫以及 `skillMcpManager` 远程服务。
- `src/client.ts`：浏览器侧客户端源码，经 esbuild 打包为单文件 IIFE `lib/client.js`。
- `src/store.ts`：三层作用域数据结构规范化、项目根目录识别与 MCP 挂载名派生。
- `src/sources.ts`：15 类内置 Agent 技能目录表、环境变量覆盖与开关状态换算。
- `src/plan.ts`：三层作用域优先级合并、同名无损禁用占位与单回合临时开关叠加。
- `src/skills.ts`：`SKILL.md` frontmatter 解析、校验与渲染。
- `src/endpoints.ts`：远程调用端点的唯一定义来源（包含包名、服务名 `skillMcpManager`、通道 `/skill-mcp-manager` 与 20 个方法名）。
- `src/remote.ts`、`src/typert.ts`、`src/logos.ts`：由 `scripts/generate-remote.mjs` 与 `scripts/generate-logos.mjs` 自动生成，禁止手动编辑。
- `lib/`：构建产物目录，由 `npm run build` 生成，不纳入 Git 版本控制。
- `assets/`：插件图标（`icon.svg`、`icon-256.png`）、品牌横幅（`branding/`）与单色品牌图标源（`logos/*.svg`）。
- `locale/` 与 `docs/plugin-*.md`：插件列表元信息与详情页说明文档。
- `test/`：五个离线测试套件与零依赖 MCP stdio 测试服务 `test/fixture/mcp-server.mjs`。

## 常用命令

```bash
npm install
npm run build             # 生成远程产物与图标模块 -> 编译宿主 -> 打包客户端
npm run typecheck         # 校验 tsconfig.json 与 tsconfig.client.json
npm test                  # 运行五个测试套件及两份生成产物一致校验
npm run generate:remote   # 重新生成 src/remote.ts 与 src/typert.ts
npm run generate:logos    # 重新生成 src/logos.ts
```

## 开发约束

1. 禁止手动修改 `src/remote.ts`、`src/typert.ts` 与 `src/logos.ts`；调整接口请编辑 `src/endpoints.ts`，增改品牌图标请编辑 `assets/logos/*.svg`（要求单 `path` 且 `viewBox` 为 `0 0 24 24`）后重新运行生成命令。
2. 界面文案面向人类阅读，统一显示会话标题或 `未命名会话(session-…)`，禁止直接暴露裸会话 ID。
3. 宿主侧 `@deepseek-ai/dsh-typert-protocol`、`@deepseek-ai/dsh-scope`、`@deepseek-ai/dsh-mcp-client`、`@deepseek-ai/schemastery` 必须通过运行时 `hostModule()` 从 DSH 安装目录解析，禁止声明进 `peerDependencies` 或在顶层静态导入。
4. 读取 MCP 工具名时优先使用 `ctx.tools.registrations.getAll(scopeKey)` 以兼容 DSH 0.4.0 的 PTC 预设，客户端通过 `ctx.get('remote:skillMcpManager')` 访问远程服务（兼容旧键名 `remote.skillMcpManager`）。
5. 提交前必须通过 `npm run build && npm run typecheck && npm test`，提交信息遵循 Conventional Commits 规范。
