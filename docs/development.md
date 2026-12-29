# 开发指南

本文面向插件开发者，介绍仓库目录、构建与测试命令、本地调试流程、测试覆盖点、开发注意事项与版本发布流程。

## 仓库目录结构

| 路径 | 说明 |
|---|---|
| `src/index.ts` | 宿主侧 Cordis 插件源码 |
| `src/client.ts` | 浏览器侧客户端源码（由 esbuild 打包为单文件 IIFE） |
| `src/endpoints.ts` | 远程接口唯一定义来源（20 个方法名、服务名与通道） |
| `src/remote.ts` / `src/typert.ts` | 自动生成的远程描述符与清单，禁止手改 |
| `src/logos.ts` | 自动生成的品牌图标路径模块，禁止手改 |
| `src/store.ts` | 记录文件规范化、项目根推导与挂载名派生 |
| `src/sources.ts` | 15 类内置 Agent 目录表与开关换算 |
| `src/plan.ts` | 候选规划、高优先级禁用占位与临时开关叠加 |
| `src/skills.ts` | `SKILL.md` frontmatter 解析、校验与渲染 |
| `lib/` | `npm run build` 产出的构建目录，不提交到 Git |
| `assets/` | `icon.svg`、`icon-256.png`、`branding/banner.jpg` 与 10 个单色品牌图标 `logos/*.svg` |
| `locale/` | 中英文插件元信息（`zh.json`、`en.json`） |
| `scripts/` | `generate-remote.mjs`、`generate-logos.mjs` 与 `install.sh` |
| `test/` | 五个离线测试套件及零依赖 MCP stdio 服务 `test/fixture/mcp-server.mjs` |
| `docs/` | 架构说明、开发指南、插件详情文案（`plugin-zh.md`、`plugin-en.md`）、界面截图（`images/`）与展示图（`showcase/`） |
| `screenshots.json` | 插件市场截图索引 |
| `cordis.patch.yml` | 声明式 bundle 补丁，向 profile 插入 loader 行 |
| `tsconfig.json` / `tsconfig.client.json` | 宿主构建与客户端类型检查配置 |

## 常用命令

```bash
npm install             # 安装开发依赖，prepare 钩子会自动执行一次 build
npm run build           # generate:remote -> generate:logos -> tsc -> esbuild
npm run typecheck       # 校验两份 tsconfig，不产出文件
npm test                # 运行五个测试套件与两份生成产物一致校验
```

`npm test` 最后会执行 `scripts/generate-remote.mjs --check` 与 `scripts/generate-logos.mjs --check`：修改 `src/endpoints.ts` 或 `assets/logos/*.svg` 后必须重新生成，否则测试与 CI 均会报错。

## 改动生效方式

| 修改内容 | 生效方式 |
|---|---|
| `lib/client.js`（客户端产物） | 刷新浏览器页面 |
| `lib/index.js`（宿主产物） | 重启 `dsh web`（Node ESM 按 URL 缓存模块） |
| `cordis.patch.yml` | 重启 `dsh web`（profile 启动时读取 bundle 配置） |
| `src/endpoints.ts` | 重新运行 `npm run build`，重启 `dsh web` 并刷新浏览器 |
| `assets/icon.svg` / `assets/logos/*.svg` | 重新运行 `npm run build` 并重启 `dsh web` |

## 本地运行与 MCP 联调

1. 执行 `npm install && npm run build`。
2. 装入独立测试 profile：`bash scripts/install.sh devtest .`。
3. 启动服务：`dsh --profile devtest --port 3105 --no-open`，在终端日志末尾获取带 token 的访问地址。
4. 打开页面进入 **设置 → SKILL管理 / MCP管理** 验证交互。

仓库内置了零依赖的 JSON-RPC stdio 测试服务 `test/fixture/mcp-server.mjs`，提供 `echo` 与 `add` 两个工具：

- 在 MCP 管理页点击 **添加服务器**，连接方式选择 **本地进程**。
- 命令填写 `node`，参数填写 `test/fixture/mcp-server.mjs`，工作目录填写仓库根目录。
- 在活跃会话中保存后，服务器卡片会列出 `mcp__<挂载名>__echo` 与 `mcp__<挂载名>__add`。若会话尚未开始对话，卡片显示「会话未激活」，发送首条消息后自动建立连接并展示工具。

## 测试覆盖范围

| 测试文件 | 覆盖内容 |
|---|---|
| `test/skills.test.mjs` | frontmatter 解析与宿主兼容的布尔写法、正文渲染、名称合法性、按 frontmatter 名称定位与路径越界防护、改名整目录迁移、缺少 description 判定 |
| `test/sources.test.mjs` | 15 类内置目录表、环境变量覆盖、会话专属目录、自定义目录、优先级顺序、`groupOn` 与 `forced` 换算及 `skillOn` 判定 |
| `test/plan.test.mjs` | 禁用技能同名占位、占位排名高于来源、近层覆盖远层、`forced` 单开行为、`withTemp` 临时叠加 |
| `test/store.test.mjs` | 存储结构规范化、空记录清理、`mountNameOf` 挂载名派生、服务器 ID 稳定性与 `storeGuardReason` 写入守卫 |
| `test/remote.test.mjs` | 端点表与宿主实现一一对应、客户端全部远程调用均存在于端点表、生成产物一致性、manifest 与 `locale/` / `docs/plugin-*.md` 资源完整性校验 |

## 开发注意事项

1. DSH `0.4.0` 工具统计：优先通过 `ctx.tools.registrations.getAll(scopeKey)` 读取工具名并按 `mcp__<挂载名>__` 过滤，确保在 PTC 预设下同样准确统计，旧版宿主回退到 `ctx.tools.getAll(scopeKey)`。
2. DSH `0.4.0` 远程服务键名：客户端优先读取 `ctx.get('remote:skillMcpManager')`，并兼容旧键名 `remote.skillMcpManager`。
3. 等待挂载激活：`agent/created` 监听器执行 `attachAgent()` 后必须 `await mountsSettled(sessionId)`，确保新会话首轮请求发出前工具已完成注册。
4. 通过 `inject` 获取 Agent 依赖：在 `agent/created` 中使用 `agent.ctx.inject(['skills'], (scoped) => scoped.skills.registerProvider(...))` 持有可自动回收的 fiber。
5. 界面面向人类展示：会话统一展示标题，无标题时展示 `未命名会话(session-…)`，禁止裸露会话 ID；服务器显示名称不做长度或字符集限制，底层标识符统一由 `mountNameOf` 派生。
6. 整份写入存储：所有配置修改统一经 `editable()` 克隆副本并经 `commit()` 校验后写回，禁止就地修改内存对象。
7. 组件渲染异常隔离：槽位组件使用 React class 组件并在 `render()` 内捕获异常，防止槽位被宿主错误边界标记为 `data-slot-error`。

## 发布流程

1. 运行 `npm run build && npm run typecheck && npm test` 确认全部通过。
2. 更新版本号：`npm pkg set version=X.Y.Z` 并执行 `npm install --package-lock-only --ignore-scripts` 同步锁文件，同时更新 `CHANGELOG.md`。
3. 提交并推送到 `main` 分支，创建并推送标签：`git tag -a vX.Y.Z -m "vX.Y.Z" && git push origin vX.Y.Z`。
4. 创建 GitHub Release：`gh release create vX.Y.Z --title "vX.Y.Z" --notes "..."`，自动触发 `.github/workflows/release.yml` 校验版本、执行构建测试并通过 OIDC 发布至 npm（预发布版本自动走 `next` 标签，稳定版走 `latest`）。
5. 执行 `npm view @awoodwhale/dsh-skill-mcp-manager dist-tags.latest --prefer-online` 确认索引就绪后，在干净 profile 中安装 `dsh plugin --profile <name> add @awoodwhale/dsh-skill-mcp-manager@X.Y.Z` 验证运行状态。

提交信息遵循 Conventional Commits 规范并采用中文描述（例如 `fix: 停用的技能同步从斜杠菜单隐藏`）。
