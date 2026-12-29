# 仓库说明

本仓库为 DeepSeek Harness（DSH）插件 `@awoodwhale/dsh-skill-mcp-manager` 的源码工程，全部核心逻辑位于 `src/` 目录，构建产物与生成文件均可由脚本复现。

## 目录结构

| 路径 | 说明 |
|---|---|
| `src/` | 源码目录：`index.ts` 为宿主插件，`client.ts` 为浏览器客户端，`endpoints.ts` 为远程端点唯一来源，`store.ts`、`sources.ts`、`plan.ts`、`skills.ts` 为离线纯逻辑模块，`remote.ts`、`typert.ts`、`logos.ts` 为脚本生成产物 |
| `lib/` | `npm run build` 产出的构建目录，不提交到 Git，`package.json` 的 `main` 与 `exports` 指向此处 |
| `assets/` | `icon.svg` 与 `icon-256.png` 为插件列表与市场图标，`branding/banner.jpg` 为打包内置横幅，`logos/*.svg` 为 10 个品牌的单色图标（WorkBuddy 复用 CodeBuddy 图标） |
| `locale/` | 插件列表与详情页元信息（`zh.json`、`en.json`） |
| `scripts/` | `generate-remote.mjs` 生成远程描述符与清单，`generate-logos.mjs` 生成 `src/logos.ts`，`install.sh` 负责安装到指定 profile |
| `test/` | 五个离线测试套件与零依赖 MCP stdio 测试服务 `test/fixture/mcp-server.mjs` |
| `docs/` | 架构说明（`architecture.md`）、开发指南（`development.md`）、插件详情页文案（`plugin-zh.md`、`plugin-en.md`）、界面截图（`images/`）与展示信息图（`showcase/`） |
| `screenshots.json` | 插件市场截图索引 |
| `AGENTS.md` / `CLAUDE.md` | 仓库开发规范与 AI 协作指引 |
| `.github/workflows/` | `ci.yml` 在 Node 24 与 26 上执行构建、生成物一致校验、类型检查、测试与打包冒烟；`release.yml` 在发布 GitHub Release 后通过 OIDC 自动发布到 npm |

## 核心约定

1. 禁止手动修改 `src/remote.ts` 与 `src/typert.ts`：它们由 `src/endpoints.ts` 生成，`npm test` 与 CI 会重新生成并逐字节比对。增删方法只需编辑 `src/endpoints.ts` 并运行 `npm run generate:remote`。
2. 禁止手动修改 `src/logos.ts`：它由 `assets/logos/*.svg` 生成，要求每个 SVG 恰好包含一条 `path` 且 `viewBox` 为 `0 0 24 24`。增改图标后运行 `npm run generate:logos`。
3. 界面展示禁止直接暴露裸会话 ID：统一显示会话标题，无标题时显示 `未命名会话(session-…)`。

## 提交与发布

提交前必须通过全部本地校验：

```bash
npm run build && npm run typecheck && npm test
```

版本发布通过推送标签并创建 GitHub Release 触发 `.github/workflows/release.yml` 自动发布至 npm，完整步骤见 [development.md](./development.md)。

## 文档与配套项目导航

- 使用与安装说明见根目录 [README.md](../README.md) 与 [README_EN.md](../README_EN.md)。
- 代码结构与实现原理见 [architecture.md](./architecture.md)。
- 本地调试、测试与发布流程见 [development.md](./development.md)。
- 若需在工作区与会话维度管理 AI 系统提示词人设，可搭配使用姐妹插件 [dsh-agent-persona](https://github.com/Awoodwhale/dsh-agent-persona)。
