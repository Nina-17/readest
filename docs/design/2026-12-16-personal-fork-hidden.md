# 个人 fork 隐藏清单

这份文档列出个人 fork 改动、隐藏的界面和服务，供审查，看有没有功能被误藏。清单按代码整理（2026-12-16）。

所有隐藏都由两个开关控制，都定义在 `apps/readest-app/src/utils/personal.ts`：

- `hideOfficialServices()`：只要构建开了 `SELF_HOSTED` 就为真，App 和网页都算。
- `hideOfficialAccount()`：只在 `SELF_HOSTED` 的**网页版**为真。App 上保留官方账号，用来同步阅读统计（D-13、D-14）。

想核对清单是否完整，可以运行：

```bash
grep -rn "hideOfficialServices()\|hideOfficialAccount()" apps/readest-app/src --include=*.ts --include=*.tsx | grep -v __tests__
```

## 1. 隐藏的入口（`hideOfficialServices`，所有平台）

| 位置 | 隐藏了什么 | 原因 | 决策 |
| --- | --- | --- | --- |
| 书库 → 设置菜单 | 「升级到 Readest Premium」 | 会员 | D-04 |
| 书库 → 设置菜单（网页） | 「下载 Readest」 | 引导装官方 App | D-04 |
| 阅读 → 书本菜单（网页） | 「下载 Readest」 | 同上 | D-04 |
| 阅读 → 视图菜单 | 「分享书籍」 | 生成官方服务器上的分享链接 | D-04 |
| 书库 → 书的右键/更多菜单 | 「分享」 | 同上 | D-04 |
| 书籍详情 → 更多 | 「分享书籍」 | 同上 | D-17 |
| 书库空状态 | 「登录以同步书库」链接 | 官方账号引导 | D-04 |
| 书库 → 书上的上传/下载按钮 | 没登录时跳去登录页 | 没登录也直接走 WebDAV 等文件同步 | D-04 |
| 设置 → 集成 | 「Send to Readest」（邮件发书） | 官方邮件服务 | D-04 |
| 设置 → 集成 | 「iCloud」 | fork 的构建没有 iCloud 权限，只能显示「不可用」 | D-17 |
| 账户页 | 会员方案对比、升级 | 会员 | D-15 |
| 账户页 | App 内购买 | 会员 | D-15 |
| 账户页 | 「管理分享链接」 | 官方分享链接 | D-15 |
| 账户页 | 「兑换礼品卡」 | 会员 | D-15 |
| 账户页 | 账户名和套餐名 | 换成「Nina」和红色的「Nina's Readest」 | D-15 |
| 账户页 → 用量 | 「翻译字符」每日额度 | 这是官方 DeepL 的额度 | D-17 |
| 启动时 | 遥测（PostHog）同意弹窗 | 不发遥测 | D-04 |
| 设置 → 行为 → 隐私，和命令面板 | 「帮助改进 Readest」开关 | 构建里没有 PostHog key，开关不起作用（Mason 2026-12-17 要求去掉） | D-04 |
| 翻译源列表 | DeepL（官方） | 走官方服务器的每日额度。在 App 上仍可在「自定义翻译」里添加自己的 DeepL key（网页版不行：DeepL 不支持浏览器跨域请求） | D-17 |
| 翻译源列表 | 顺序改成 Google 在最前 | 原来存的 deepl（上游默认值）会退到第一个可用的源，要让它退到 Google，不退到在 Mason 网络下返回 403 的 Bing | D-17 |
| 朗读 → 语音列表（阅读时的语音面板，和设置 → 朗读 → 语音） | 「Readest Voice」整组，引擎也不再启动 | 每个声音都要 Plus 或 Pro；不启动，就不会每次打开朗读都去请求官方语音目录 | D-17 |

## 2. 只在网页版隐藏（`hideOfficialAccount`）

| 位置 | 隐藏了什么 | 原因 | 决策 |
| --- | --- | --- | --- |
| 书库 → 设置菜单 | 「登录」 | 网页版只用 WebDAV，不登官方账号（免费账号最多 3 台设备） | D-14 |
| 设置 → 集成 | 「Readest Cloud」同步开关 | 同上 | D-14 |
| 翻译源列表 | Azure（Bing）、Yandex | 网页上要登录才能用，网页版又没有登录入口。网页版只剩 Google 和自定义翻译 | D-17 |

## 3. `SELF_HOSTED` 自带的效果（上游代码，fork 没改）

`SELF_HOSTED` 打开后，下面这些行为由上游代码自己改变。它们是解锁或换了提示，不是隐藏：

- **付费功能全部解锁**（`utils/access.ts` 的 `isCustomizationAllowed`）：自定义翻译和朗读、朗读音频离线下载、Audiobookshelf 离线下载、Anki 关联、LocalSend 配对、文件同步（WebDAV/S3 等）。
- **X-Ray 和 AI 语境词典**不再用官方额度，改用自配的 OpenAI 兼容接口。没配接口时，提示「在自定义翻译里添加接口」（D-16）。
- **网页版**可以添加局域网地址的 OPDS 书库。

## 4. 构建时去掉的（`.github/workflows/personal-build.yml` 和本地构建脚本）

- PostHog 统计 key 清空，构建时会检查一遍，确认确实清空了。
- Sentry DSN 清空，不上报崩溃。
- Mac 版关掉应用内更新，不会提示去装官方版本。

## 5. 修正，不算隐藏

- 朗读 → 离线音频：没登录时（比如网页版）误挂的 Premium 标记已去掉，功能本来就能用（D-17）。

## 6. 特意保留的

- App 登录后显示的官方「云同步存储」额度（设置菜单、账户页「用量」和「管理存储」）。它不是会员推销，Mason 决定保留（D-17）。

## 审查要点

如果某个功能找不到了，先对照第 1、2 节。第 1 节里最可能误伤的是下面这几项：

- **分享书籍**：只是官方分享链接，书本身的导出不受影响。
- **Send to Readest**：只是邮件发书，LocalSend、WebDAV 导入不受影响。
- **DeepL**：只藏了官方额度版。自己的 DeepL key 仍可在 App 的「自定义翻译」里添加，网页版不行。
- **网页版翻译源**：只剩 Google 和自定义翻译。Bing 和 Yandex 在网页上要登录。
