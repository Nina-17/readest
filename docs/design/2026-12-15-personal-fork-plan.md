# Readest 个人 fork 实施计划

> 依据：[2026-12-15-personal-fork.md](2026-12-15-personal-fork.md)（已定稿）。状态：待开始。

每一步都能单独完成和验证。动 kaede 的那一步按 kaede 运维规则走（Mason 同意后再改，改完记文档）。

## 第 1 步　部署密钥实测（D-12）　✅ 2026-12-15 通过

1. 在 Mac 上生成 ed25519 密钥对，写进临时目录（权限 600），用 `gh repo deploy-key add --allow-write` 加公钥，用 `gh secret set` 从文件读入私钥；不显示，做完删掉本地文件。
2. 在临时分支 `spike/deploy-key` 上放一个只打印一行的测试工作流，再让一个手动触发的工作流用部署密钥推送一个「改了 `.github/workflows/` 的提交」到这个分支。
3. 通过的标准：推送成功，并且推送触发了测试工作流。
4. 清理：删除临时分支和测试工作流。不通过就改用 GitHub App（要 Mason 在网页上操作）。

## 第 2 步　个人版补丁（D-03、D-04、D-05）　✅ 2026-12-15 完成，提交在本地 main（未推送）

实施时和设计的出入（Claude 默认，已告知 Mason）：
- 离线朗读音频不用改代码：`isTTSCacheInPlan` 走 `isCustomizationAllowed`，本来就认 `isSelfHosted()`（设计时看漏了）。只加了测试锁住这一点。
- 书封面下的云图标**保留**，只去掉「未登录就跳登录页」：WebDAV 上有、本机没有的书靠它下载，走 WebDAV、不需要账号（`useBookTransferActions.handleBookDownload` 先试文件同步后端）。
- 同类入口一起藏：阅读器「视图」菜单里的「分享书」、空书库页的「登录以同步书库」。
- 遥测弹窗：不弹；PostHog 层面保持 opt-out。
- 没动的登录跳转：其余都在 Premium 判断后面（SELF_HOSTED 下走不到），或属于官方账号功能（Readest Voice 试听、Discord 状态，后者只在桌面版）。

验证：`pnpm test` 全部通过（1538 个文件；本机 Node 26 需 `NODE_OPTIONS=--no-experimental-webstorage`，且先跑 `pnpm setup-vendors`）；`pnpm lint` 通过（3 条提示都在没改的文件里）；新测试在补丁前因断言失败（`expected [...] to not include 'share'`）。`pnpm dev-web` 下 SELF_HOSTED 开/关各看了书库菜单、空书库页、设置→集成，开时入口都不见，关时和上游一致。没在 App 里看（第 4 步出 IPA 后再看）。

按仓库规则先写测试再改代码。

1. 新增一个 fork 专用文件（如 `src/utils/personal.ts`），提供「是否隐藏官方入口」的判断，内部就是 `isSelfHosted()`。
2. 各入口加一行判断：书库菜单的登录/账号、云文件传输、升级 Premium、下载 Readest；阅读器书本菜单的下载 Readest；书封面下的云图标；书菜单的分享书；集成页的 Readest Cloud 和 Send to Readest；遥测同意弹窗。
3. `access.ts` 的 `isTTSCacheAllowed` 加上 `isSelfHosted()`。
4. 验证：
   - `pnpm test`、`pnpm lint` 通过；
   - `pnpm dev-web` 分别在开、关 `SELF_HOSTED` 时打开，开时入口都不见，关时和上游一致；
   - 核实待议项：藏掉云图标后，WebDAV 上有、本地没有的书怎么取。
5. 补丁是一个（或几个）独立提交，提交信息写明来自哪条决策。

## 第 3 步　网页镜像工作流 `personal-build.yml`（D-07、D-11）✅

1. 触发：`main` 推送、手动。只编 `linux/amd64`，用上游的 `Dockerfile`。
2. 构建前在 CI 里把 `apps/readest-app/.env` 中的 PostHog 变量置空（只改 CI 工作区，不提交）。
3. 标签：`<package.json 版本>-<序号>` 和 `sha-xxx`，推到 `ghcr.io/nina-17/readest`；包设为公开，kaede 拉取不用登录。
4. 验证：手动跑一次，在 kaede 上 `docker pull` 能拉到，本地起一次确认首页 200、入口已藏。

完成（2026-12-15，提交 65ae42e1c，运行 49488990446，约 13 分钟）。和计划的出入：

- 文件名改成 `personal-build.yml`：版本号单独一个 job（`version`），镜像是 `web` job。第 4 步的 iOS 作为同一工作流的另一个 job 加进来，自然和镜像同号（D-11），不用两个工作流去抢号。
- 编号存成 git tag（`0.12.26-1`），同一提交重跑沿用原号。
- 构建缓存用 `type=gha`，不在 ghcr 里留 buildcache 标签。
- 包不用手动设公开：它通过 `org.opencontainers.image.source` 关联到公开仓库，继承了公开可见性，匿名能拉。

验证：kaede 上匿名 `docker pull ghcr.io/nina-17/readest:0.12.26-1` 成功；临时容器只绑 127.0.0.1，`/library` 返回 200，`SELF_HOSTED=true`；前端包里官方 PostHog key（base64 和解码后）出现 0 次，上游 0.12.26 镜像里是 2 个文件；通过 SSH 隧道打开，设置菜单第一项是「Fullscreen」，没有登录、云文件传输、下载、升级。临时容器、镜像、隧道已清理，在用的 `readest-readest-1` 没动。

## 第 4 步　iOS 工作流（D-09、D-10、D-11）　✅ 2026-12-15（IPA 本地构建）

上游的 `release.yml` 里没有 iOS 构建，这一步要从头写，可能要几轮试错。

1. 在 macOS runner 上装 Rust iOS 目标和依赖，按 `NEXT_PUBLIC_SELF_HOSTED=true` 构建网页部分，再用 Tauri 构建 iOS，关闭签名，打成 `.ipa`。不提供 `SENTRY_DSN`，置空 PostHog。
2. 产物发到 fork 的 Releases，tag 和镜像同号。
3. 如果在 CI 上卡住，先在本机 Mac 跑通，再搬到 CI。
4. 验证：Mason 在 iPhone 上下载，在 LiveContainer 里安装打开，WebDAV 同步正常（这也补上了 kaede 那边「App 端同步没测」）。核实待议项：App 的 `API_BASE_URL`、LiveContainer 能否订阅源提示更新。

**实际情况（2026-12-15）**：没有单独的 `personal-ios.yml`，iOS 和 macOS 都是 `personal-build.yml` 里的 job（新决策：macOS 也一起出，Apple 芯片、ad-hoc 签名、关掉自动更新、只出 `.app` 的 zip；0.12.26-4 已发布）。iOS 在 CI 上踩了三个坑：

- 上游把 `src-tauri/gen` 整个 gitignore，只强制提交了手调的文件，`Sources/`、图标、启动页、主 App 的 `Info.plist` 都只在作者本机。解决：`tauri ios init` 生成，再 `git checkout` 还原上游文件、拷图标，`Info.plist` 用 `.github/personal-ios-Info.plist` 补（init 不生成它）。
- GitHub 的 Apple 芯片 runner 经常排不到（15 分钟没人接就取消）。
- GitHub 上最新的 Xcode 是 26.6（Intel 镜像只有 26.3），`tauri-plugin-native-bridge` 的 `OnDeviceLLM.swift` 要用更新 SDK 里的 FoundationModels 接口，编不过。**所以 CI 的 iOS job 暂时 `if: false`，等 runner 有 Xcode 27 再打开。**

**本地构建**（Mason 的 Mac，Xcode 27.3；大文件都在移动硬盘 Sylphy 上，0.12.26-8 就是这样出的，首次 9 分钟）：

```bash
B=/Volumes/Sylphy/Projects/readest-build
source $B/env.sh      # RUSTUP_HOME/CARGO_HOME 在 Sylphy，外加 xcrun shim
cd $B/src && git fetch origin && git checkout --detach origin/main
git submodule update --init   # 跳过 gstack 也行
pnpm install --frozen-lockfile --store-dir $B/pnpm-store
pnpm --filter @readest/readest-app setup-vendors
cd apps/readest-app
sed -i '' -E 's/^(NEXT_PUBLIC_DEFAULT_POSTHOG_[A-Z0-9_]*)=.*/\1=/' .env
pnpm tauri ios init --ci && git checkout -- src-tauri/gen/apple
s=src-tauri/gen/apple/Assets.xcassets/AppIcon.appiconset && rm -f $s/*
cp src-tauri/icons/ios/AppIcon-512@2x.png ../../.github/personal-ios-AppIcon/* $s/
sed "s/0\.0\.0/$(jq -r .version package.json)/g" ../../.github/personal-ios-Info.plist > src-tauri/gen/apple/Readest_iOS/Info.plist
NEXT_PUBLIC_SELF_HOSTED=true SENTRY_DSN= CI=true pnpm tauri ios build --ci --no-sign
# 产物：src-tauri/gen/apple/build/arm64/Readest.ipa，改名后用 .github/personal-release.sh 上传到同号 Release
```

- `$B/src` 是主仓库的 git worktree（detached）。`git checkout` 前先 `git checkout -- apps/readest-app/.env` 还原改动。
- `$B/shim/xcrun` 只拦 `xcrun simctl list runtimes --json`：Tauri 编真机包也要求装了模拟器运行时（约 8 GB），其实用不到。
- 本机装了：Homebrew 的 rustup、cocoapods（带 ruby）、libimobiledevice。Xcode 的 DerivedData 在内置盘（约 2 GB），编完删掉。
- 0.12.26-8 的 IPA 已检查：没签名，包名和版本对，URL scheme、文档类型、小组件、分享扩展都在，包里找不到官方 PostHog key。Mason 在 LiveContainer 里装好能打开（数据文件夹选独立的），自述没发现问题。

## 第 5 步　同步工作流 `personal-sync.yml`（D-06、D-08、D-12）

1. 每天定时 + 手动：取上游最新正式版本 tag；已经合入就退出。
2. 在 Actions 里 merge 进 `main`，用部署密钥推送；推送会触发第 3、4 步。
3. 冲突或失败时让工作流失败（GitHub 默认会发失败邮件），日志里写明冲突的文件。
4. 验证：手动跑一次。没有新版本时应该直接退出；用一个旧 tag 做一次演练（在临时分支上）。

## 第 6 步　停用上游工作流（D-07）✅（随第 3 步完成）

2026-12-15 实测：fork 里的上游工作流**没触发过就没注册**，`gh workflow disable` 对没注册的返回 404；关掉 Actions 再推 main、推临时分支，都不会注册。所以第 2 步的 3 个提交是在**关掉 Actions 的情况下**推到 main 的（没有任何运行），之后已重新打开 Actions。
改为在第 3 步第一次带 `personal-*` 工作流推 main 时处理：推送后立刻取消上游工作流的运行（docker-image、codeql、pull-request、scorecard、nix-build、vercel-merge 会因 push 到 main 触发），再逐个 `gh workflow disable`。spike 留下的两个工作流记录已停用。

`gh workflow disable` 停用上游自带的工作流，只留 `personal-*`。列出停用清单记进设计文档。

2026-12-15 随第 3 步推送完成。已停用（disabled_manually）：codeql、docker-image、nix-build、pull-request、scorecard、vercel-merge，以及 spike-pusher、spike-target。这次推送触发的上游运行：Nix、PR checks、CodeQL 被取消；docker-image 在构建步骤失败（merge 被跳过，没推任何镜像）；vercel-merge 因没有凭据失败；scorecard 只跑了扫描（成功，无副作用）。

还没注册、因此没停用的：android-e2e、nightly、nix-update-inputs、release、try-appimage、upload-to-r2、nix-deps-check、pr-gate。它们靠定时、手动、PR 或 release 触发，push main 不会触发；fork 里的定时工作流 GitHub 默认不跑。以后若在 Actions 页面出现，再逐个 disable。

## 第 7 步　kaede 切换到 fork 镜像（kaede 运维规则，需 Mason 同意）　✅ 2026-12-16

1. kaede 仓库 `stacks/readest/compose.yaml` 的镜像改成 `ghcr.io/nina-17/readest:<版本-序号>`；确认 Renovate 能识别 ghcr 这个包。
2. `deploy.sh` dry-run → apply；容器 healthy、首页 200、入口已藏、WebDAV 同步正常。
3. 更新 kaede 的 `current-state.md`、`history.md`，commit 并 push。

结果：kaede 的 `stacks/readest` 换成 `ghcr.io/nina-17/readest:0.12.26-21`（kaede 仓库 d8eda29），只重建了 readest。验证通过：容器 healthy、日志无报错；`https://kaede.tail0b7483.ts.net:3003` 首页和 `/library` 返回 200；网页实际加载的 81 个脚本里有 fork 独有的字符串（`Nina's Readest`、`Nina-17/readest`），说明跑的是 fork 的包；WebDAV 未登录 PROPFIND 401、对 3003 的 CORS 预检 204；重建后 `kaede-readest-check` 成功，Kuma「Readest」收到 up 心跳。没验证：在浏览器里点开菜单亲眼看入口已藏、在 Readest 设置里实际连 WebDAV 同步（Remote Control 下内置浏览器的点击要 Mason 在电脑上批准，没人批准）；入口已藏在第 3 步用同一套代码的 0.12.26-1 看过。Renovate 不识别这个镜像，改由 kaede 月度维护第 0 步「Readest」更新版本号，Renovate 跳过它。回滚：compose 改回 `ghcr.io/readest/readest:0.12.26`（镜像还在 kaede 上）。kaede 记录已更新（kaede 仓库 5451376）。

## 收尾

- 设计文档的待议项逐条关掉或说明。
- fork 的 README 顶部加一段说明这是个人版、改了什么（可选）。
- 更新记忆。

## 顺序

1 → 2 → 3 → 4 → 5 → 6 → 7。第 2、3、4 步互不依赖，可以换顺序；第 5 步依赖第 1 步；第 7 步依赖第 2、3 步。
