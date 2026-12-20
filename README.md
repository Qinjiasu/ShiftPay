# ShiftPay

**工时工资本 · 一键打卡记班 · 加班倍率 / 小费 / 扣休自动计算 · 发薪对账与 CSV / 工资明细卡导出**：`$0.99` 终身买断的纯本地离线工具 iOS App（免费下载，$0.99 非消耗型内购解锁 Pro）。

| | |
|---|---|
| Bundle ID | `com.qgg.shiftpay` |
| SKU | `com-qgg-shiftpay` |
| 显示名称 | ShiftPay（zh-Hans 商店名 `ShiftPay - 工时工资本`，en-US `ShiftPay: Timesheet & Pay`） |
| 最低系统 | iOS 17.0（仅 iPhone 竖屏） |
| Swift | 5.0（Xcode 26 / `macos-15` runner，`SWIFT_STRICT_CONCURRENCY: minimal`） |
| 工程生成 | XcodeGen（`project.yml`） |
| Team ID | `A24PNS4YTS` |
| ASC App ID | `6849875900` |
| 内购 | `com.qgg.shiftpay.pro.lifetime`（ASC IAP ID `6849875860`，非消耗型 `$0.99` 终身买断，175 地区，家人共享） |
| 描述文件 | `ShiftPay AppStore`（`IOS_APP_STORE`，ID `S9YSB5V7GR`，UUID `9446a1d7-8e6d-4976-a275-d0116cf1256d`） |
| 支持邮箱 | gegesuiyuan@gmail.com |
| 常驻入口 | `https://x.com/Qgg1688` |
| 官网（Pages） | <https://qinjiasu.github.io/ShiftPay/> |

## 功能

- **⏱️ 打卡记班（`ClockView`）**：选择工作 → 一键「上班打卡」（每秒刷新已赚金额）→ 「暂停午休 / 继续工作」→ 「下班结算」（确认日期 / 起止时间 / 扣休 / 倍率 / 小费 / 备注并保存入流水）。计时状态持久化到本机 UserDefaults，重启 App 不丢。
- **➕ 补录一班**：日期、工作、上下班时间、无薪休息（0 / 30 / 45 / 60 分）、倍率（1.0x / 1.5x / 2.0x）、小费 / 补贴、备注，实时计算工时与合计。
- **🧾 近期班次流水**：按日期倒序，标注加班 / 节假日倍率与示例；点按编辑、删除（二次确认）；内置 5 条多工种示例班次（3 份示例工作），可一键清空或重置。
- **📊 发薪对账（`PaycheckView`）**：本周 / 双周 / 本月切换 + 上一期 / 下一期导航；发薪小票大卡（预计到手实发、税前合计、总 / 正常 / 加班倍率工时、基础薪资、加班费、小费、0–40% 可调估算预扣税率）；按工作拆分（Pro）；一键导出 UTF-8 BOM `.csv` 工资对账单（Pro）与生成 `1080×1350` 工资明细长图（系统分享面板保存 / 分享）。
- **💼 多份工作（`JobsView`）**：免费版 1 份工作；Pro 解锁无限份兼职 / 副业（名称、色标、默认时薪、默认扣休、默认加班倍率、设为默认）。
- **⚙️ 设置与付费墙（`SettingsView` / `ProPaywallView`）**：货币符号（`$ / ¥ / HK$ / £ / €`）、StoreKit 2 `$0.99` 终身 Pro 购买与恢复购买；出厂六件套（白天 / 夜晚 / 跟随系统、中英文实时切换、@Qgg1688 入口、反馈邮箱 `gegesuiyuan@gmail.com`、纯自愿推荐分享含 1080×1350 推荐海报、`requestReview` + App Store 评分页 `id6849875900`）、本机五星评分卡。
- **隐私**：零联网业务代码、零第三方 SDK、零账号；班次 / 工作 / 计时 / 设置只写在本机 UserDefaults；`PrivacyInfo.xcprivacy` 声明 UserDefaults（CA92.1）、不收集、不追踪；不申请任何敏感权限；`ITSAppUsesNonExemptEncryption=false`。

## 构建

```bash
brew install xcodegen
cd ShiftPay
xcodegen generate
open ShiftPay.xcodeproj        # Signing & Capabilities 里选 Team A24PNS4YTS
```

静态自检（不需要 Xcode）：

```bash
python3 ../_checks/swiftcheck.py $(find Sources -name "*.swift")   # tree-sitter 语法：0 错误
python3 scripts/symbol_check.py                                    # 符号 / 本地化键交叉检查
python3 scripts/make_icon.py                                       # 重新生成 1024 图标
```

云端签名编译走 `Qinjiasu/ValuesCalc` 的 Actions（`scripts/release_all.sh` 已加入 `ShiftPay`：`com.qgg.shiftpay` / `ShiftPay AppStore` / `profiles/ShiftPay_AppStore.mobileprovision`，并固定构建号 `461`）。把 `scripts/APPS.txt` 改成 `ShiftPay` 推送即可，跑完复位为 `ValuesCalc`。

## 目录

| 路径 | 内容 |
|---|---|
| `Sources/ShiftPayApp.swift` | `@main`、环境注入（Appearance / StoreManager / ShiftStore / ToastCenter） |
| `Sources/Support/` | `Theme`、`Appearance`、`L10n`、`ColorHex`、`Haptics`、`AppLinks`、`ImageUtil` |
| `Sources/Services/` | `StoreManager`（StoreKit 2） |
| `Sources/Models/` | `ShiftModels`（数据模型、日期与格式化）、`ShiftStore`（状态、计算、持久化）、`CSVExporter`、`SharePosterRenderer` |
| `Sources/Views/` | `ContentView`、`ClockView`、`ShiftSheetView`、`PaycheckView`、`JobsView`、`JobSheetView`、`SettingsView`、`PaywallView`、`Components` |
| `Resources/` | `Info.plist`、`PrivacyInfo.xcprivacy`、`Assets.xcassets`（AppIcon / AccentColor）、`en.lproj` / `zh-Hans.lproj` |
| `docs/` | GitHub Pages 三页（`index.html` / `privacy-policy.html` / `support.html`）+ `icon.png` + `.nojekyll` |
| `scripts/` | `make_icon.py`、`symbol_check.py` |
