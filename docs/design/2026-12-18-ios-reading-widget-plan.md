# iOS 阅读小组件：实施计划

> 设计：[2026-12-18-ios-reading-widget.md](2026-12-18-ios-reading-widget.md)　·　状态：第 1–6 步已在本地提交（Mason 2026-12-18 确认开工）　·　2026-12-18

规则：每一步先写测试、看它失败，再写代码；不用 `any`；代码尽量少。每步做完在本地提交一次，署名 `Co-Authored-By: Claude Code (Claude Opus 5.5) <noreply@anthropic.com>`。全部做完之前不 push；本地构建、打 IPA 都先问 Mason。路径相对 `apps/readest-app/`。

> 实际落地与计划的出入：纯逻辑叫 `ReadingGoal.swift`（不是 `ReadingGoalModel.swift`），测试叫 `ReadingGoalTests.swift`；配置和时间线合在 `ReadingGoalWidget.swift` 里，没有单独的 `ReadingGoalIntent.swift`；扩展最低版本没改；Rust 测试用 `cargo test -p tauri-plugin-native-bridge --lib`（`pnpm test:rust` 只跑 Readest 本体）。

## 第 1 步：JS 算出最近 7 天的秒数

- **新文件**（fork 自有）：`src/services/widget/readingWidgetStats.ts`
  - `getRecentDailySeconds(quarters, now, days = 7): { date: string; seconds: number }[]`：纯函数，复用上游 `getDailySeconds()`，按本地日期从今天往前取 7 天，没读的日子补 0。
  - `loadRecentDailySeconds(appService)`：`StatisticsDb.open()` → `getQuarterHourDurations()` → 上面的纯函数；出错返回 `undefined`，不影响书快照。
- **测试**：`src/__tests__/statistics/readingWidgetStats.test.ts`。覆盖：跨午夜的一刻钟、某天没读补 0、只取 7 天、时区（`TZ` 设成非 UTC）。
- 上游文件：不动。

## 第 2 步：先等统计写完，再发快照（D-13 的竞态）

- 问题：退后台时，`ReadingStatsTracker` 的 `persist()` 和 `useHomeScreenWidgets` 的发快照同时开始，快照可能读到旧的秒数。
- 做法：在第 1 步的新文件里放一个 `trackStatsWrite(promise)` 和 `waitForStatsWrites()`。上游 `ReadingStatsTracker.tsx` 改一行，把 `void persist(...)` 换成 `trackStatsWrite(persist(...))`。`loadRecentDailySeconds` 读库前先 `await waitForStatsWrites()`。
- **测试**：同一个测试文件。写入还没完成时开始读，断言读到的是写完之后的结果。
- 上游改动：`ReadingStatsTracker.tsx` 1 行。

## 第 3 步：把秒数搭在 `update_bookshelf_widget` 上送过去（D-14）

- 上游文件，每处一两行：
  - `src/utils/bridge.ts`：`UpdateBookshelfWidgetRequest` 加 `dailySeconds?: { date: string; seconds: number }[]`。
  - `src/services/widget/bookshelfWidget.ts`：iOS 分支里调 `loadRecentDailySeconds`，放进 `request`。它也进指纹，所以秒数变了才会重新发。
  - `src-tauri/plugins/tauri-plugin-native-bridge/src/models.rs`：`UpdateBookshelfWidgetRequest` 加 `#[serde(default)] pub daily_seconds: Option<Vec<DailySeconds>>`，新结构 `DailySeconds { date, seconds }`（camelCase）。
  - `ios/Sources/NativeBridgePlugin.swift`：`UpdateReadingWidgetRequestArgs` 加 `let dailySeconds: [DailySecondsArgs]?`；`update_bookshelf_widget` 里有值就写。
- **新 Swift 文件**（fork 自有）：`ios/Sources/ReadingStatsWriter.swift`，把 `[{date, seconds}]` 编成 JSON，写进 App Group 的 `readingStatsSnapshot` 键。App Group 名用 `AppGroupBridge.suiteName`。
- **测试**：
  - vitest：iOS 上发出的请求带 `dailySeconds`；Android 上不带。
  - Rust：缺了 `dailySeconds` 的 JSON 照样能解析，带了的能读到（`pnpm test:rust`）。
  - Swift：`ReadingStatsWriter` 的编码，放在 `Tests/PluginTests/`，用 `swiftc` 在 Mac 上跑。
- 检查：`pnpm fmt:check`、`pnpm clippy:check`。

## 第 4 步：小组件的纯逻辑（不依赖 SwiftUI）

- **新文件**：`src-tauri/gen/apple/ReadestWidget/ReadingGoalModel.swift`
  - 读 `readingStatsSnapshot`，按当前日历的一周首日，排出本周 7 天的秒数，未来的日子标成未到。
  - 每天的状态：已达标 / 未达标 / 今天（带进度）/ 未到。
  - 「还差几分钟」：向上取整，达标后为 0，界面显示「今日目标已达成」。
  - 下一个本地零点（给时间线用）。
  - 封面取色：平均色 → 限制亮度和饱和度 → 渐变的两端；深色模式再暗一档；没有封面就用中性深色。
- **测试**：`src-tauri/gen/apple/ReadestWidgetTests/ReadingGoalModelTests.swift`，放在扩展的源文件夹以外，不会编进扩展。用 `swiftc` 把模型和测试编在一起跑。覆盖：一周首日是周日和周一两种情况、跨周、目标刚好达到、没有快照、过了午夜。

## 第 5 步：小组件界面和配置

- **新文件**，都在 `src-tauri/gen/apple/ReadestWidget/` 下：
  - `ReadingGoalWidget.swift`：`AppIntentConfiguration`，kind `ReadingGoalWidget`，三种尺寸；provider 给出两个条目，一个是现在，一个是下一个零点。
  - `ReadingGoalIntent.swift`：「每日目标」（5/10/15/20/30/45/60，预设 5）和「配色」（封面取色 / 橙色 / 跟随系统，预设封面取色）。
  - `ReadingGoalViews.swift`：小、中、大三种视图，照 `overview-v3.html` 的 A 行画。书的数据用上游的 `WidgetSnapshotStore`；着色模式用 `widgetAccentedRenderingMode(.fullColor)` 和 `.widgetAccentable()`；点击照 D-07。
  - `Localizable.xcstrings`：简体中文和英文。
  - `ReadingGoalAssets.xcassets`：单色图标（从 `ic_launcher_monochrome.png` 复制，作为模板图）。
- 上游改动：`ReadestWidgetBundle.swift` 加一行。先查 `WidgetBundleBuilder` 能不能在 16.4 的扩展里写 `if #available(iOS 17, *)`；不能就把 `project.yml` 里扩展的最低版本改成 17。
- **检查**：所有新 Swift 文件对照 iOS SDK 做类型检查（`swiftc -typecheck -sdk $(xcrun --sdk iphoneos --show-sdk-path) -target arm64-apple-ios17.0`）。界面本身没有单元测试，靠装机看（D-15）。

## 第 6 步：工程文件

- 在 `src-tauri/gen/apple` 下跑 `env -u FORCE_COLOR xcodegen generate`，核对 `project.pbxproj` 的 diff：只多了第 5 步的新文件、`zh-Hans` 区域和最低版本（如果改了），App Group、签名等已有设置不变。冒出无关改动就撤掉，改成手工加条目。
- 新文件用 `git add -f` 提交（`src-tauri/gen` 在 `.gitignore` 里）。
- 不提交 mockups 里的封面图，也不提交嵌了它们的 `overview-v2.html`、`overview-v3.html`。

## 第 7 步：整体检查，然后交给 Mason

- 跑 `pnpm test`、`pnpm lint`、`pnpm fmt:check`、`pnpm clippy:check`、`pnpm test:rust`，以及第 3、4 步的 Swift 测试。
- 问 Mason 要不要打 IPA。打包走 `ios-fakesign.sh`。
- 装机后请 Mason 截图看：三种尺寸 × 三种配色 × 浅色、深色、着色主屏；点书能打开；过了午夜今天会归零。
- 提交留在本地，和别的 `apps/` 改动攒在一起再推。

## 动到的上游文件（共 7 个）

`bridge.ts`、`bookshelfWidget.ts`、`ReadingStatsTracker.tsx`、`models.rs`、`NativeBridgePlugin.swift`、`ReadestWidgetBundle.swift`、`project.pbxproj`（重新生成），可能还有 `project.yml`（最低版本那一个数字）。其余都是 fork 自己的新文件。
