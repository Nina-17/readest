# Readest 个人 fork 设计

> 状态：已定稿（2026-12-15 Mason 确认）；议题组 D 进行中　·　开始：2026-12-15　·　最后更新：2026-12-15

## 议程

| # | 议题 | 状态 | 结论 |
|---|------|------|------|
| **A** | **改什么、怎么改** | | 已回放 |
| 0 | 基于官方上游，还是基于现成的 fork | ✅ 已定 | D-02 |
| 1 | 改动方式：怎么藏入口，才能少和上游冲突 | ✅ 已定 | D-03 |
| 2 | 要藏的入口清单 | ✅ 已定 | D-04 |
| 3 | 依赖官方付费云的功能（Premium 朗读、翻译）怎么处理 | ✅ 已定 | D-05 |
| 4 | 数据外发默认关闭 | ✅ 已定 | D-01 |
| **B** | **跟上游与构建** | | 已回放 |
| 5 | 分支模型和跟上游的节奏 | ✅ 已定 | D-06 |
| 6 | 网页版镜像：GitHub Actions → ghcr → kaede | ✅ 已定 | D-07、D-08、D-11、D-12 |
| 7 | iOS 构建（在哪构建） | ✅ 已定 | D-10 |
| 7.1 | 装进 LiveContainer 还是内置 SideStore 原生安装 | ✅ 已定 | D-09 |
| **C** | **界面** | | |
| 8 | 书库主页小改（自定义 CSS 还是改代码） | ✗ 推迟 | Mason：「以后再说」；记入待议 |
| **D** | **官方账号与 WebDAV 共存** | | 2026-12-15 第 4 步后开议 |
| 9 | 为什么要官方账号、和 D-03/D-04 的关系 | ✅ 已定 | D-13 |
| 10 | 哪些设备登录（免费账号限 3 台） | ✅ 已定 | D-14 |
| 11 | 放回哪些入口、哪些继续藏 | ✅ 已定 | D-15 |
| 12 | X-Ray、AI 语境词典用官方额度还是自配接口 | ✅ 已定 | D-16 |
| 13 | 剩下的会员和官方额度内容（DeepL、Readest Voice、iCloud） | ✅ 已定 | D-17 |

状态：○ 待议　▶ 进行中　⏸ 挂起　✅ 已定　✗ 已推翻/取消

## 背景与动机

Mason fork 了 readest/readest（github.com/Nina-17/readest），只给自己用：网页版已部署在 kaede（上游镜像 0.12.26，只部署前端 + 通用 WebDAV 同步，2026-12-15 网页端同步已验证），iPhone/iPad 准备用 LiveContainer 装自签的 App。

想去掉商业版的部分，原因是**碍眼**：「主要是碍眼，用不上的入口都藏起来。」不是为了瘦身代码。
界面不太满意，但不大改（「维护难度也比较高，后续不好跟更新」），可能小改主界面。

## 目标 / 非目标

- **目标**：用不上的商业、账号入口看不到；能长期跟上上游更新；iOS 能自签装到 iPhone/iPad；网页版改用 fork 自己构建的镜像。
- **非目标**：删商业代码本身；大改 UI。
- **反目标**：每次合并上游都要手工解决一堆冲突。

## 约束

- 上游更新极快：2026-11-15 到 12-15 大约 600 个提交、5 个版本。
- 本机 Mac 有 Xcode，可以本地构建 iOS。
- kaede 部署规则见 kaede 仓库（端口表、Mason 同意后改动）。

## 决策日志

### D-01 数据外发默认关闭，靠构建参数，不改代码
<议题 #4 · 2026-12-15 · 决定者：Claude 默认（已告知）>

- **结论**：fork 的构建不注入 `SENTRY_DSN`（App 的错误上报因此完全关闭），并把 PostHog 的构建变量（`NEXT_PUBLIC_DEFAULT_POSTHOG_*`）置空，让使用统计连初始化都没有。设置里原有的「遥测」开关保留，不用管。
- **理由**：两者都由构建时的环境变量控制，不改一行代码，和上游零冲突。Mason：「可以关掉的话就行。」

### D-02 以官方上游为基础，现成 fork 只借鉴
<议题 #0 · 2026-12-15 · 决定者：用户>

- **问题**：有没有现成的、经常更新的 fork 已经做了「藏入口」，可以直接跟它。
- **候选**：

  | 方案 | 优点 | 缺点 |
  |------|------|------|
  | 跟 readest/readest，借鉴 Gratis 的改法 | 不依赖别人；改动只有我们要的 | 藏入口要自己做 |
  | 跟 Moranjianghe/gratis-readest | 已藏 Readest Cloud 集成行、关遥测、每天自动合并上游 | 「登录」等入口仍在；多了品牌、数据目录、打包改动；无 iOS 和网页镜像；一人维护、上游改动不审核直接进 main |

- **结论**：继续跟官方上游。
- **理由**：Gratis 只覆盖了要藏的一小部分，大部分改动是我们用不到的桌面/Android 发布流程；以它为基础反而多一层依赖。
- **影响**：议题 #1 可以参考 Gratis 改过的文件（`IntegrationsPanel.tsx`、`SettingsMenu.tsx`、`library/page.tsx`、`AuthContext.tsx`、新增 `src/config/appConfig.ts`）。

### D-03 一个 fork 专用开关文件 + 每个入口一行判断
<议题 #1 · 2026-12-15 · 决定者：用户>

- **问题**：怎么藏入口，才能少和上游冲突。
- **候选**：

  | 方案 | 优点 | 缺点 |
  |------|------|------|
  | 新增一个开关文件，入口处加单行判断 | 藏得干净、可控；冲突小、好解 | 要改约 10 处 TSX |
  | 只用 CSS 隐藏 | 几乎不冲突 | 菜单项没有稳定选择器，上游改结构就失效，有些入口藏不住 |
  | 删代码 | — | 每次合并都冲突；非目标 |

- **结论**：新增 fork 专用文件（参考 Gratis 的 `src/config/appConfig.ts`），入口处只加一行判断；不删上游代码。
- **理由**：改动集中、每处只有一行，合并上游时冲突小且一眼能看懂。
- **影响**：议题 #2 列出具体入口；Gratis 的登录处理（`AuthContext.tsx`）可参考。

### D-04 要藏的入口清单
<议题 #2 · 2026-12-15 · 决定者：用户>

- **结论**：按调研笔记「商业、账号入口盘点」表藏：登录/账号、云文件传输、升级 Premium、下载 Readest、书封面下的云图标、分享书、集成页的 Readest Cloud 和 Send to Readest、遥测同意弹窗。保留 AI 助手、发送到附近设备、NeoDB。`/user`、`/auth` 页面本身不动。
- **实施调整（2026-12-15）**：书封面下的云图标保留、只去掉未登录跳登录页（WebDAV 取书靠它）；另藏阅读器「视图」菜单的「分享书」和空书库页的「登录以同步书库」。详见实施计划第 2 步。
- **理由**：只藏为官方账号、官方云服务存在的入口；能自己配置或本地可用的功能留着。
- **影响**：Premium 角标的朗读、翻译归议题 #3。

### D-05 Premium 朗读、翻译：靠 SELF_HOSTED，另解锁离线音频
<议题 #3 · 2026-12-15 · 决定者：用户>

- **问题**：带 Premium 角标的功能在 fork 里怎么办。
- **调研**：`SELF_HOSTED` 打开、没登录时，`isCustomTranslatorAllowed`、`isCustomTTSAllowed` 都返回 true：自定义翻译器（自己的 OpenAI 兼容接口或 DeepL key）和自定义朗读服务直接可用，角标消失。内置翻译 Azure、Google、Yandex 不用登录；需要官方账号的 DeepL 在没登录时自动不列出（`translators/providers/index.ts`）。剩下朗读播放器的「离线音频」：`isTTSCacheAllowed` 只认付费套餐，不看 SELF_HOSTED；它在本机用同一引擎预合成（`services/tts/TTSDownloader.ts`），不经过官方服务器。
- **候选**：解锁（和 SELF_HOSTED 一起生效）/ 藏掉这一行 / 不动。
- **结论**：解锁：在 `access.ts` 的 `isTTSCacheAllowed` 加上 `isSelfHosted()`。
- **实施更正（2026-12-15）**：调研说错了。`isTTSCacheAllowed` 经 `isTTSCacheInPlan` → `isCustomizationAllowed`，本来就认 `isSelfHosted()`，离线音频在 SELF_HOSTED 下已经解锁，不用改代码；只加了测试。
- **理由**：和上游对自托管放开自定义翻译、朗读的做法一致；改一行。
- **影响**：App 构建也必须带 `NEXT_PUBLIC_SELF_HOSTED=true`（App 没有运行时环境变量），记入议题 #7。

### D-06 用 merge 跟上游，只跟正式版本
<议题 #5 · 2026-12-15 · 决定者：用户>

- **候选**：

  | 方案 | 优点 | 缺点 |
  |------|------|------|
  | merge 进 main | 不用强推；好自动化；同一冲突只解一次 | 历史夹着合并提交 |
  | rebase 补丁栈 | fork 改动一目了然 | 每次强推；每个补丁都可能冲突 |
  | 跟正式版本 tag | 稳定；版本号和 kaede 镜像对得上；iOS 不用天天重装 | 新功能晚几天到 |
  | 跟 main | 最新 | 开发中代码偶尔会坏 |

- **结论**：上游每发一个正式版本，就把那个 tag merge 进 fork 的 `main`。
- **理由**：补丁只有十来行，merge 的缺点不明显，又最方便 GitHub Actions 全自动；正式版本更稳。
- **影响**：议题 #6、#7 的构建都以「main 上合入了新版本」为触发。

### D-07 网页镜像：自己写精简工作流，停用上游工作流
<议题 #6 · 2026-12-15 · 决定者：用户（停用、kaede 升级方式为 Claude 默认（已告知））>

- **调研**：上游 `.github/workflows/docker-image.yml` 按 `github.repository_owner` 推镜像，在 fork 里会推到 `ghcr.io/nina-17/readest`；每次编 amd64 + arm64；标签只有 `main`、`latest`、`sha-xxx`，版本号标签要发 Release 才有。
- **候选**：自己写精简工作流 / 沿用上游的。
- **结论**：新增 fork 专用工作流：main 有新提交时只编 linux/amd64，标签为「上游版本-序号」（如 `0.12.27-1`，版本取自 `apps/readest-app/package.json`），外加 `sha-xxx`；构建时置空 PostHog 变量（D-01）。上游的工作流在 GitHub 设置里停用（不删文件，避免冲突）。kaede 的 compose 锁定版本号，交给现有 Renovate 和月度维护升级。
- **理由**：新文件不和上游冲突；kaede 的规则要求锁版本，带版本号的标签 Renovate 才能识别。

### D-08 上游新版本自动合并
<议题 #5/#6 · 2026-12-15 · 决定者：用户>

- **结论**：fork 专用的同步工作流定时检查上游最新正式版本，开 PR 把 tag merge 进 main；能干净合并且构建通过就自动合并；有冲突或构建失败时通知 Mason。（做法已由 D-12 修改：不走 PR，直接合并推送；D-19 又改为随 kaede 月度维护手动运行。）
- **理由**：Mason 不想每月点 5 次；自动合并不等于自动上线，kaede 仍由 Renovate/月度维护决定何时升级。
- **影响**：通知渠道在实施时定（GitHub 通知邮件即可，或者 Bark）。

### D-09 iOS 装进 LiveContainer
<议题 #7.1 · 2026-12-15 · 决定者：用户>

- **候选**：

  | 方案 | 优点 | 缺点 |
  |------|------|------|
  | 装进 LiveContainer | 不占 App 名额和 App ID；LiveContainer 的 Refresh All 管刷新 | 没有桌面小组件、分享扩展；iCloud/Apple 登录/CarPlay 不可用 |
  | 内置 SideStore 原生安装 | 小组件、分享扩展可用 | 长期占 1 个 App 名额；带扩展占 3 个 App ID（App ID 一周过期、刷新时重新注册，所以一直占着，上限同时 10 个） |

- **结论**：装进 LiveContainer。
- **理由**：读书、锁屏朗读、WebDAV 同步都正常，少的只是两个便利入口，不值得长期占名额。
- **影响**：iOS 工程不用为扩展做任何改动；以后想要小组件，同一个未签名 IPA 可以直接原生装。导书走 App 内「文件」导入，或在网页版导入后 WebDAV 同步。
- **参考**：https://faq.altstore.io/altstore-classic/app-ids 、https://livecontainer.github.io/docs/installation/lc_sidestore

### D-10 iOS 由 GitHub Actions 构建未签名 IPA
<议题 #7 · 2026-12-15 · 决定者：用户（构建参数为 Claude 默认（已告知））>

- **候选**：GitHub Actions（macOS 机器）/ 本机 Mac。
- **结论**：main 合入新版本后，fork 专用工作流在 GitHub 的 macOS 机器上构建**未签名** IPA，发到 fork 的 Releases；Mason 在 iPhone/iPad 下载后用 LiveContainer 覆盖安装（保留数据）。iOS 工程一行不改：构建时关签名（扩展照常打包但不会用到）；写入 `NEXT_PUBLIC_SELF_HOSTED=true`；不给 Sentry DSN、置空 PostHog。Bundle ID 不改。
- **理由**：每月约 5 个版本，自动化比手动省事；公开仓库的 macOS 机器免费；本机 Mac 留作备用。

### D-11 构建触发统一为「main 有新提交」，IPA 与镜像同号
<定稿补充 · 2026-12-15 · 决定者：Claude 默认（定稿补充）>

- **问题**：审稿时发现 D-07 写「main 有新提交」触发，D-06、D-10 写「main 合入新版本」触发，前后不一致。
- **结论**：网页镜像和 iOS IPA 都在 `main` 有新提交时构建，用同一个编号「上游版本-序号」（如 `0.12.27-1`）：镜像标签和 Release tag 相同。
- **理由**：补丁很少改，多出的构建可以忽略；网页版和 App 保持同一份代码，出问题时按编号就能对上。

### D-12 同步用仓库专属部署密钥推送，不走 PR
<定稿补充 · 2026-12-15 · 决定者：用户>

- **问题**（审稿发现）：Actions 自带的 `GITHUB_TOKEN` 不能推送改了 `.github/workflows/*` 的提交（上游经常改），它开的 PR 也不会触发其他工作流，D-08 的全自动跑不起来。Mason 要「一劳永逸」、不用轮换的方案。
- **候选**：

  | 方案 | 优点 | 缺点 |
  |------|------|------|
  | 部署密钥（只对 Nina-17/readest，有写权限） | 不过期；Claude 用 `gh` 生成并存 secret，Mason 不用动手 | 依赖「部署密钥推送能改工作流、能触发构建」，要实测 |
  | GitHub App | 不过期，权限更细 | Mason 要在网页上建 App、安装、存两个 secret |
  | 细粒度 PAT | 简单 | 会过期，要定期轮换 |

- **结论**：部署密钥。同步工作流发现新版本 → 在 Actions 里 merge 进 `main` → 用部署密钥推送 → 推送触发镜像和 IPA 构建（D-11）。有冲突或构建失败就通知 Mason。私钥只存在仓库 secret 里，生成时不显示、不落盘、不进 Git。
- **实施第一步**：实测部署密钥推送「改了工作流文件的合并提交」能成功、且会触发构建；不行就改用 GitHub App。
- **实测（2026-12-15）✅ 通过**：部署密钥「personal-sync (Actions)」（读写，只对本仓库）已加上，私钥存为仓库 secret `SYNC_DEPLOY_KEY`，本地不留。临时分支上，Actions 用它推送了一个改 `.github/workflows/` 的提交，推送成功，并触发了另一个工作流（run 49480396157）。临时分支已删除。

## 调研笔记

### SELF_HOSTED=true 做了什么（2026-12-15）
- 它**解锁**付费功能，不隐藏入口：`src/utils/access.ts` 里 `isSelfHosted()` 让自定义翻译器、AI 额度检查、OPDS 等按付费用户处理；WebDAV 等第三方同步也靠它打开。
- kaede 上的网页版（已设 SELF_HOSTED）书库菜单里仍有：「登录」「云文件传输」「下载 Readest」；每本书封面下有官方云的上传/下载图标。设置的集成页里还有 Readest Cloud 一行，`src/app/user/` 有账号和订阅页面。
- 结论：要藏入口，必须改代码。

### 现成的 fork（2026-12-15，GitHub API）
上游共 2036 个 fork。按星数和最近推送筛选，再和上游 main 比较领先/落后的提交数：

| fork | 跟上游 | 做了什么 | 适合我们吗 |
|---|---|---|---|
| Moranjianghe/gratis-readest | 落后 0、领先 81；GitHub Actions 每天自动合并上游 | 中文维护者。WebDAV/S3/GDrive/OneDrive 不要求账号；**隐藏集成页的 Readest Cloud 一行**；关 telemetry；独立数据目录 `GratisReadest`；改了品牌和更新地址。和上游差 75 个文件，大多是测试、CI、打包。**保留登录**；发布 Android、Windows、Linux，**没有 iOS、没有网页镜像** | 最接近，但只做了一部分 |
| inkzer0/OpenRead | 落后 0、领先 40 | 只做网页版，改成 Cloudflare Workers + R2 存书，删了 Docker 部署 | 不合适：绑 Cloudflare，和 kaede + WebDAV 方案冲突 |
| luoji12103/readest-self-hosted | 落后 637 | 自建同步服务端 | 不合适：落后太多，方向是自建后端 |
| ywz626/readest-selfhosted | 落后 197 | 自建同步服务端，解锁云空间 | 同上 |
| Gssassin/Irreadest | 落后 338，11-26 后没更新 | 关自动更新、把免费套餐伪装成 Pro | 不合适：停更，而且做法是伪造套餐 |
| 0x0501/readest | 和上游一样 | 没有改动 | — |

Gratis 的同步流程（`docs/branch-sync.md`）：能干净合并就直接推到 main，不审核；发布包从 main 构建。只有 1 个星，一个人维护。

### 商业、账号入口盘点（2026-12-15，按界面文字搜代码）
| 入口 | 位置 | 依赖什么 | 建议 |
|---|---|---|---|
| 登录 / 账号 | 书库菜单 `SettingsMenu.tsx:361,367` | 官方账号 | 藏 |
| 云文件传输 | 书库菜单 `SettingsMenu.tsx:371`、`TransferQueuePanel` | 只走 Readest 官方存储（`library/page.tsx` 注释） | 藏 |
| 升级到 Readest Premium | 书库菜单 `SettingsMenu.tsx:482` | 官方付费 | 藏 |
| 下载 Readest | 书库菜单 `SettingsMenu.tsx:484`、阅读器书本菜单 `BookMenu.tsx:388`（仅网页版） | 官网 | 藏 |
| 书封面下的云上传/下载图标 | `BookItem.tsx:~350` | 未登录时点击只会跳登录页 | 藏 |
| 分享书（生成链接） | 书的菜单 `BookshelfItem.tsx:282`、`ShareBookDialog` | 官方服务器 | 藏 |
| 集成页：Readest Cloud、Send to Readest | `IntegrationsPanel.tsx:803,941` | 官方云 / 付费邮件投递 | 藏 |
| 遥测同意弹窗 | `Providers.tsx:279` | PostHog | 藏（D-01 置空 key 后不该再问） |
| AI 助手 | 设置 `AIPanel` | 支持 Ollama、OpenRouter 自己的 key | 保留 |
| 发送到附近设备 | 书的菜单（LocalSend，局域网） | 本地 | 保留 |
| NeoDB 登录 | 集成页 | 第三方 | 保留 |
| 带「Premium」角标的朗读、翻译选项 | `TTSPanel`、`LangPanel`、`TTSPlayerSheet` | 官方付费 | 归议题 #3 |
| `/user`、`/auth` 等页面 | 路由 | — | 入口藏了就到不了，页面本身不动 |

### LiveContainer 与 SideStore（2026-12-15）
- LiveContainer README「Limitations」：不支持 App 扩展；guest App 的 entitlements 不生效；guest 之间数据不隔离；远程推送不可用；自定义 URL scheme 可能不行。IPA 不用签名，由 LiveContainer 用自己的证书签。
- LiveContainer 宿主 Info.plist 声明了后台模式 `audio`（Readest 锁屏朗读需要），并把自己注册为所有文件类型的打开者。
- Readest iOS（`src-tauri/gen/apple`）：主 App + ShareExtension + ReadestWidget 三个 target；entitlements 含 App Group、iCloud、Sign in with Apple、associated domains、CarPlay audio。
- 装进 LiveContainer：少小组件、分享扩展；iCloud、Apple 登录、CarPlay 用不了（免费账号原生装也用不了）。
- LiveContainer+SideStore 版：内置 SideStore「只占 3 个免费名额中的 1 个」就能刷新 LiveContainer 和其他 App；自动刷新快捷指令用 LiveContainer 的「Refresh All Apps」替换 SideStore 的（https://livecontainer.github.io/docs/installation/lc_sidestore）。原生装的 Readest 也在内置 SideStore 的「我的 App」里，会一起刷新（据文档推断，未实测）。
- 原生安装的代价：占 1 个 App 名额；每个扩展是独立的 bundle（`com.bilingify.readest.ShareExtension`、`.ReadestWidget`），各需一个 App ID，所以保留扩展共占 3 个；免费账号每 7 天最多注册 10 个 App ID。SideStore 安装时可以选择去掉扩展，只占 1 个。
- 两种安装用同一个未签名 IPA，构建方式不受影响。

### 自定义界面 CSS（2026-12-15）
- 设置 → 杂项（`MiscPanel.tsx`）有两个 CSS 框：书本内容的 `userStylesheet`，界面的 `userUIStylesheet`。
- 界面 CSS 由 `hooks/useUICSS.ts` 注入，**书库页**（`library/page.tsx:391`）和阅读器（`FoliateViewer.tsx`）都生效。
- 全局的界面 CSS 存在本机设置里，WebDAV 不同步设置，所以每台设备要各贴一次。

### 数据外发
- Sentry：只在 App（Tauri）里，DSN 在构建时从 `SENTRY_DSN` 读（`src-tauri/src/sentry_config.rs`），没设就关闭。网页版没有。
- PostHog：key 以 base64 写在提交进仓库的 `apps/readest-app/.env`。默认不收集：新用户 90% 直接退出，10% 弹窗问；设置里有开关（`ControlPanel.tsx`）。

### 商业代码的分布
- 支付：Stripe、Apple、Google 三套（`src/libs/payment`、`src/app/api/{stripe,apple,google}`）。
- 和套餐判断有关的文件约 32 个。

### iOS
- `src-tauri/gen/apple` 里除了主 App 还有 ReadestWidget（小组件）、ShareExtension（分享扩展）、SentrySupport。LiveContainer 里扩展类组件大概率用不了（待议题 #7 核实）。
- Bundle ID：`com.bilingify.readest`。

### 官方账号同步改由 kaede 接管的工作量（2026-12-16，只读评估，未开工）

起因：免费账号限 3 台设备（D-14）。要让设备数不受限，就把只走官方的同步改走 kaede WebDAV。等真有需要再开工，每期开工前先讨论设计。

- **只走官方的类别**：账户页「账号与偏好设置」组的 10 项，即词典、背景、OPDS 目录、Audiobookshelf 服务器、翻译器、语音朗读服务、应用设置、阅读统计、生词本、凭据。书、进度、笔记、字体、书籍数据已走 WebDAV（`SyncCategoriesSection.tsx` 的 `PROVIDER_GATED_SET` 和 `LIBRARY_MEDIA_SET`）。
- **估算**：合计新写约 2000–2500 行（含测试），分期做，每期能单独上线。建议顺序 1 → 2 → 4 → 3。

| 期 | 类别 | 做法 | 规模 |
|---|---|---|---|
| 1 | 阅读统计 | 本地库 `statisticsDb.ts` 存逐页事件，按（书, 页, 开始时间）去重、时长取大，`applyRemoteEvents` 收远端事件，删除有标记。每台设备只写自己的文件（如 `Readest/stats/<设备编号>/<年-月>.json`），拉取时读别的设备有更新的文件。推送点和 BookOrbit、Grimmory 并列（`ReadingStatsTracker.tsx`），另有统计页拉取、朗读统计、删除和合并统计几处。历史随第一次推送整份上传 | 约 600 行 |
| 2 | 应用设置、OPDS、ABS、翻译器、朗读服务，及词典、背景的清单 | 共用 replica 同步：逐字段 HLC 后写者胜、删除优先，合并函数 `mergeReplica` 在客户端 `libs/crdt.ts` 里就有；官方服务器只是用 `crdt_merge_replica` 存。`initReplicaSync` 接受自定义 client（push / pull / pullBatch），写一个存 WebDAV 文件的 client，每台设备一个文件 | 约 600–800 行 |
| 3 | 词典、背景的文件本身 | 现在经 `replicaBinaryUpload.ts` 传官方存储；照字体走 WebDAV 的写法（`sync/file/fonts.ts`）改存 kaede | 约 400 行 |
| 4 | 生词本 | 单独接口 `/api/sync/vocabulary`，合并在服务器（状态取新、例句并集），App 端要补一份合并 | 约 300 行 |
| 不做 | 凭据 | 凭据含 WebDAV 自己的密码，先有鸡还是先有蛋；加密口令的 key 也在官方（`/api/sync/replica-keys`）。每台设备各填一次 | — |

- **另要做**：replica 同步现在登录官方账号才启动（`EnvContext.tsx` 的 `initReplicaSync`，及 `useReplicaPull.ts`、`cloudSyncActivation.ts`、`syncCategories.ts` 等处的门槛），类别开关也在账户页里。不登录也能同步，要改这些门槛，开关挪到集成设置的 WebDAV 页。这是跟上游最容易冲突的部分。
- **做完后**：可以完全不登官方账号，设备不限，网页版也同步全部内容；官方账号只剩存储额度，可再定是否藏掉。
- **风险**：上游 replica 层改得勤，但我们只换 client 一层；上游若自己做「统计走文件同步」且格式不同，要迁移一次；WebDAV 比官方慢，统计首次全量上传较久。

### D-13 加回官方账号，只为同步阅读统计；和 WebDAV 共存
<议题 #9 · 2026-12-15 · 决定者：用户> · 部分推翻 D-03 / D-04

- **起因**：Mason 的核心需求是阅读统计在各设备间同步。代码里统计（以及设置）只走 Readest Cloud：文件后端（WebDAV/S3）只同步书、进度、笔记、字体（`SyncCategoriesSection.tsx` 的 `PROVIDER_GATED_SET`）。
- **结论**：加回官方账号和 Readest Cloud 同步，与 kaede WebDAV 并用；同时保持「纯净」：会员、升级等提示继续藏。`SELF_HOSTED=true` 保留（WebDAV 免费、自定义翻译/朗读在本地解锁）。
- **分工**：Readest Cloud 管统计、设置；kaede WebDAV 管书，进度、笔记、字体两边都同步。书对 Readest Cloud 关掉（App 里「同步类别」的开关，不改代码；Claude 默认，已告知），不占官方额度。
- **代价**：统计和设置回到官方服务器（隐私让步，Mason 接受）。服务器端仍按免费账号算（设备数、存储额度）。
- **影响**：D-03 的开关文件拆成两类判断（账号入口 / 其他官方入口）；D-04 的清单按 D-15 调整。

### D-14 iPhone、iPad、Mac 登录；网页版只用 WebDAV
<议题 #10 · 2026-12-15 · 决定者：用户>

- **问题**：官方免费账号最多 3 台设备同步。登录时 App 问官方服务器（`/api/auth/sessions` 返回是否超限），超限就拦下；同步接口本身不查台数（2026-12-16 更正，原写「客户端绕不过」）。这是官方免费方案的规则，fork 不绕开它（2026-12-16，Mason 问过，Claude 拒绝）。Mason 的设备是 iPhone、iPad、Mac 加 kaede 网页版，共 4 台。
- **候选**：A 三台 App 登录、网页只用 WebDAV / B 四台都登、开会员、kaede 加反向代理（官方 API 的 CORS 白名单只有 `web.readest.com` 和 Tauri，浏览器不能直连）/ C 换一台不登。
- **结论**：A。Mason：网页版不常用。
- **影响**：kaede 不用加转发；网页版（`isWebAppPlatform()`）的登录入口继续藏，否则会请求 kaede 自己而失败（Claude 默认，已告知）。

### D-15 放回的入口和继续藏的入口
<议题 #11 · 2026-12-15 · 决定者：用户>

- **放回（App 端）**：设置菜单的「登录」；集成设置里的「Readest Cloud」开关；登录后的「账户」页，但页内会员方案、升级、购买部分藏掉（同步类别、已登录设备、存储用量、同步密码留着）。
- **放回（所有平台，和登录无关）**：「云文件传输」。D-04 藏错了：它也显示 WebDAV 的上传下载队列（`TransferQueuePanel.tsx` 按 provider 显示）。
- **继续藏**：分享书（含阅读器菜单和书库多选的分享）、Send to Readest（Mason：都不太需要）、升级 Premium、下载 Readest、遥测询问、空书库页的「登录以同步书库」（设置菜单已有登录入口）。
- **核对**：fork 补丁一共 14 处判断，逐处看过，除「云文件传输」外没有藏错的。

### D-16 X-Ray、AI 语境词典用自配的 OpenAI 兼容接口，不接官方额度
<议题 #12 · 2026-12-15 · 决定者：用户>

- **背景**：`SELF_HOSTED` 下代码直接跳过官方 AI（`contextProvider.ts`、`useAICredits.ts`），登录后也不会用官方每周免费额度。自配接口是 App 自带功能（设置 → 自定义翻译），SELF_HOSTED 下已解锁。
- **结论**：用自配接口，不改代码。
- **理由**：零改动、少一处和上游冲突；模型和费用自己定。提示词都在源码（翻译 `translators/custom/prompts.ts`，可在 App 里自定义；语境词典 `dictionaries/contextDictionary.ts`；X-Ray `xray/extract.ts`，写死）。

### D-17 藏掉剩下的会员和官方额度内容
<议题 #13 · 2026-12-16 · 决定者：用户>

- **起因**：Mason 实际使用时看到：翻译源里有官方 DeepL，额度用完会提示升级；朗读语音标着 Plus/Pro；账户页显示「翻译字符」额度；iCloud 一直显示不可用。他的要求：「不想看到任何的会员相关的内容」。
- **结论**：自用版里不再出现以下内容：
  - 官方 DeepL 翻译源。自配的 DeepL key 仍可在 App 上添加。
  - Readest Voice 整组语音，引擎也不再启动。
  - 书籍详情页的「分享书籍」。
  - 网页版的 Azure（Bing）和 Yandex：要登录才能用。
  - 账户页的翻译字符额度。
  - iCloud 同步这一项（签名没有 iCloud 权限，修不了）。
- **翻译源顺序**：Google 排第一。原来存的 deepl 会退到第一个可用的源，这样就退到 Google，不退到 Bing。
- **保留**：官方云同步存储额度（Mason：「6 不藏」）。
- **审查**：子 agent 查过一遍误伤，发现的 1–5 已修。
- **核对**：Anki、ABS 离线、LocalSend 配对、朗读离线下载等，在 `SELF_HOSTED` 下本来就已解锁，不用改。只修了一处：朗读离线下载没登录时误挂的 Premium 标记。
- **暂缓**：选 Google 翻译偶尔显示 Bing 403，原因是切换翻译源时的竞态。Mason：「先忽略，再出现再说」。
- **清单**：所有隐藏点见 `2026-12-16-personal-fork-hidden.md`。

### D-18 检查更新改查 fork 自己的 Release；「关于」页写明 fork
<议题 #14 · 2026-12-16 · 决定者：用户>

- **起因**：隐藏开关只在构建时生效，App 里没有开关。「检查更新」和启动时的更新说明连的是官方，「关于」页全是官方内容。Mason：检查更新改查自己的仓库，方便下载最新 IPA；macOS 做成一键更新。
- **版本号**：打包脚本把 Release 号（如 `0.12.26-21`）写进 `NEXT_PUBLIC_FORK_VERSION`，`getAppVersion()` 优先用它；Mac 的 Tauri 版本号也设成它。比较用 semver：`-21 > -20`，`0.12.27-1 > 0.12.26-30`。
- **iOS**：Mason 现在用 LiveContainer 内置的 SideStore 原生安装（不在 LiveContainer 里跑）。App 查 `api.github.com/repos/Nina-17/readest/releases/latest`，有新版弹窗，两个按钮：「用 SideStore 安装」跳 `sidestore://install?url=<IPA>`；「打开发布页面」作后备。核实过源码：LiveContainer+SideStore 的构建脚本给 LiveContainer 注册了 `sidestore` scheme，收到后转给内置 SideStore；SideStore 的 `install` 读 `url` 参数（已 URL 解码）下载安装。
- **SideStore 源**：每个 Release 带 `source.json`，地址固定 `https://github.com/Nina-17/readest/releases/latest/download/source.json`。SideStore 会核对 IPA 的 `CFBundleShortVersionString`、`CFBundleVersion`、文件大小，且源要声明 App 的全部权限键，所以 IPA 的 `CFBundleVersion` 改成 Release 序号（21），`publish.sh` 从 IPA 里读出隐私键和权限写进源。
- **macOS**：Tauri 自带更新器，fork 自己的签名密钥（私钥在 Mac 的 `~/.tauri/nina-readest-updater.key`，权限 600，Mason 另存一份到密码管理器）。公钥和地址 `releases/latest/download/latest.json` 在构建时用 `--config` 传入，不改源码里的官方配置。丢了私钥：已装的 App 收不到一键更新，要手动重装一次。
- **官方更新**：自用版不再显示官方更新说明，也不走官方测试版渠道，「测试版」开关隐藏。
- **「关于」页**：官方版权行保留，下加「Nina's Readest — a personal fork of Readest」；源代码链接改成 Nina-17/readest（网页版对外服务，AGPL 要给出改过的源码）；服务条款、隐私政策保留（App 仍用官方账号）；Discord、Reddit 入口去掉。网页版没有更新器，不显示「检查更新」按钮。
- **发布流程**：`TAG=<tag> bash mac-build.sh`、`ios-build.sh`、`publish.sh`（都在 Sylphy 的 `readest-build/scripts/`）。`publish.sh` 没有 Release 时会建一个，说明取上一版以来 main 的 first-parent 提交标题。最新的 Release 必须带 `latest.json` 和 `source.json`。
- **顺手**：fork 里停用了上游的「Release Readest」工作流（每次发 Release 都会触发并失败）。

### D-19 跟上游改为随 kaede 月度维护；安装包本地打，CI 只出镜像
<2026-12-16 · 决定者：用户>

- **起因**：第 5 步原本做的是每天定时同步。Mason 复查后不要每天同步。另外两个问题：GitHub 上编不了 iOS，因为 runner 的 Xcode 太旧（第 4 步）；Mac 构建经常等不到 runner，15 分钟后被取消。而且 CI 打的 Mac 包关了更新、没有更新签名，还会覆盖本地发布的同名 zip（0.12.26-21 就被覆盖了，已传回本地版）。
- **结论**：
  1. `personal-sync.yml` 去掉定时，只能手动运行，在 kaede 每月 8 号的月度维护里跑。
  2. 维护会话一开始就派一个子会话做 Readest，自己接着做其他步骤。
     - 子会话开在 kaede 文件夹里：`start_session` 不带 `cwd`，`use_worktree: false`。
     - 子会话先用 `change_directory` 搬到本仓库。不行的话，用 `request_directory` 请求本仓库，并用绝对路径干活。然后再请求 Sylphy 上的 `readest-build`。
     - 开不了子会话时，改用后台子代理。派之前，维护会话先替它请求这两个文件夹。子代理遇到要拿主意的冲突，就带回给维护会话。
  3. 子会话的工作：同步；有冲突就解决、跑测试再推；等新 tag 和网页镜像；如果 Sylphy 挂着，就本地打 Mac 和 iOS 包并直接发布，**不用问 Mason**（Mac 版能在 App 内一键更新）；最后报回 tag。Sylphy 没挂载时，只报告镜像已好，等 Mason 说「打包」再打。
  4. 维护会话拿到 tag 后改 kaede 的 compose 镜像，随部署验证、记录。kaede 的 Renovate 跳过 `ghcr.io/nina-17/readest`：它不认 `<版本>-<序号>` 这种版本号，14 天规则也会拦住当月刚构建的镜像。
  5. `personal-build.yml` 在 CI 上只留 version 和 web 两个 job，iOS 和 macOS 两个 job 都是 `if: false`；`personal-*.yml` 加进 `paths-ignore`。
- **理由**：
  - **派子会话的方法**（2026-12-16 实测）：月度维护常在 Remote Control 下做。这时 `start_session` 带 `cwd` 去开别的文件夹的会话会被拒绝，所以子会话只能开在 kaede 文件夹里。在 kaede 文件夹里的会话，改工作目录以外的文件默认要逐个批准，所以要先拿 Readest 文件夹的权限。`request_directory` 在 Remote Control 下请求文件夹，是立即批准的。`change_directory` 还没实测，第一次月度维护时确认。
  - **节奏**：每月一次和 kaede 升级的节奏对得上，也不会每天收失败邮件；上游大约每月发几个版本，晚几天不影响。本地包带更新签名，能一键更新，CI 包反而会把它覆盖。发布不再问 Mason，是因为 Mac 版已经能在 App 内一键更新。
- **影响**：改写 D-08 的「定时检查」和 D-10 的「GitHub Actions 构建 IPA」。冲突不再靠失败邮件通知，而是在维护时当场解决。kaede 的第 22.1 节加了第 0 步「Readest」，要等计划第 7 步完成后才生效。

## 待议 / 遗留问题

- [ ] Bark 告警、App 端同步还没测（来自 kaede 部署，不属于本设计）
- [ ] 实施时核实：App 的 `API_BASE_URL` 指向哪里（内置翻译等是否经它代理；指向 kaede 则只在 tailnet 内可用）（来自 #7）
- [x] 实施时核实：LiveContainer 能否订阅 AltStore 源自动提示更新 → 改用 SideStore 源和 App 内检查更新（D-18）
- [ ] D-18 实机验证：iPhone 上点「用 SideStore 安装」、SideStore 源提示更新；Mac 两个版本之间一键更新
- [ ] 实施时核实：书封面下的云图标藏掉后，另一台设备上「WebDAV 上有、本地没有」的书怎么下载（打开时是否自动拉取）（来自 #2）
- [ ] 上游 Actions 工作流在 fork 里停用的清单（来自 #6）
- [ ] 官方账号实测：我们的构建能否登录官方账号、统计能否同步（D-13，实施后在 Mac 或 iPhone 上测）
- [ ] 官方账号同步改由 kaede 接管（2026-12-16 只评估，等需要时再做）：见调研笔记「官方账号同步改由 kaede 接管的工作量」
- [ ] 书库主页小改（#8，2026-12-15 推迟）。先弄清 Mason 不满意的是外观还是结构：外观用界面 CSS（可打包进构建作默认样式，所有设备生效）；结构要改组件代码

## 最终设计

### A. 改什么、怎么改（2026-12-15 回放）

继续跟官方 readest/readest（D-02）。fork 的产品改动只有一层「个人版」补丁，全部由**自托管开关**驱动：

- **开关**：沿用上游已有的 `SELF_HOSTED` / `NEXT_PUBLIC_SELF_HOSTED`，不另造一个。网页版在 kaede 的 compose 里已经设了；App 在构建时写进去。（我的提议：理由是上游已经用它解锁付费功能，「自托管 = 不用官方账号」语义正好，少一个开关就少一处要维护的东西。）
- **fork 专用文件**：一个新文件放「是否隐藏官方入口」的判断（D-03），各入口只加一行 `&&`。
- **藏的入口**：登录/账号、云文件传输、升级 Premium、下载 Readest、书封面下的云图标、分享书、集成页的 Readest Cloud 和 Send to Readest、遥测同意弹窗（D-04）。
- **解锁**：离线朗读音频（D-05）；自定义翻译器和朗读服务靠 SELF_HOSTED 本来就可用。
- **数据外发**：构建时不给 Sentry DSN、置空 PostHog key，不改代码（D-01）。

预计改动：1 个新文件，约 10 个文件各 1–3 行。

### B. 跟上游与构建（2026-12-15 回放）

fork 的 `main` = 上游最新正式版本 + 个人版补丁 + fork 专用工作流。全部自动：

1. **同步工作流**（fork 专用，手动运行，随 kaede 月度维护，D-19）：取上游最新的正式版本 tag，在 Actions 里 merge 进 `main`，用仓库专属部署密钥推送（D-06、D-12）；有冲突时由月度维护派出的子会话当场解决。
2. **网页镜像工作流**：`main` 有新提交时（D-11）只编 amd64，推 `ghcr.io/nina-17/readest:<上游版本>-<序号>`（D-07）。kaede 的 compose 锁这个版本号，由 Renovate 和月度维护决定何时升级，所以合并不等于上线。
3. **iOS 工作流**：同一时机在 GitHub 的 macOS 机器上编未签名 IPA，发到 fork 的 Releases，tag 和镜像同号（D-10、D-11）。Mason 下载后在 LiveContainer 里覆盖安装（D-09）。（2026-12-16 起改为本地打 IPA 和 Mac 包、本地发布，CI 只出镜像，见 D-19。）
4. 上游自带的十几个工作流在 GitHub 设置里停用，不删文件（D-07）。

两种构建都带 `SELF_HOSTED`，都不带 Sentry、PostHog（D-01、D-05）。

（我的提议：fork 专用工作流都放新文件，名字统一加前缀，例如 `personal-*.yml`，一眼能和上游区分开。）

### 风险

- 部署密钥方案未实测（D-12），实施第一步验证。
- 上游改了被补丁触及的那几行时，自动合并会冲突，需要人工处理（预期少见，每处只有一行）。
- 藏掉书封面云图标后，跨设备取书的路径待核实（见待议）。
- 同步自动合并不审核上游代码，上游代码会在 fork 的 Actions 里运行；secret 只有部署密钥（权限限本仓库）和 `GITHUB_TOKEN`。

### 留给实施时再定的细节

见「待议 / 遗留问题」里标为「实施时核实」的项；书库主页小改（#8）推迟。
