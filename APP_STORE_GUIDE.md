# ShiftPay · App Store Connect 建档速查（2026-12-20）

| 项 | 值 |
|---|---|
| App | ShiftPay（zh-Hans 展示名 `ShiftPay - 工时工资本`，en-US `ShiftPay: Timesheet & Pay`；原拟 `ShiftPay: Shift & Pay Log` 已被其他账号占用） |
| Bundle ID | `com.qgg.shiftpay`（资源 `3RG62796LN`） |
| SKU | `com-qgg-shiftpay` |
| ASC App ID | `6849875900` |
| App Info ID | `c52fc053-4f80-44bd-bbac-951f7a204037`（zh-Hans loc `ca9d77f8-3706-405f-b573-e286b1c5523b`） |
| 版本 | `1.0.0`（version id `17679f14-026e-42d1-8b8a-da679efb8c0e`，zh-Hans verLoc `18b505fe-df1e-43e0-ac7b-c8296e5efead`，`PREPARE_FOR_SUBMISSION`） |
| 内购 | `com.qgg.shiftpay.pro.lifetime`（IAP ID `6849875860`，NON_CONSUMABLE，familySharable=true，`$0.99`，175 地区，zh-Hans「ShiftPay Pro 终身版」+ en-US「ShiftPay Pro Lifetime」，state `MISSING_METADATA` 只差审核截图） |
| 描述文件 | `ShiftPay AppStore`（`IOS_APP_STORE`，ID `S9YSB5V7GR`，UUID `9446a1d7-8e6d-4976-a275-d0116cf1256d`，ACTIVE）→ `downloads/profiles/shiftpay.mobileprovision`（12,103 B） |
| 构建 | **`1.0.0 (461)`**（build id `f6d5abd7-b617-4014-b7f2-44babbd74ffb`，`VALID`，`usesNonExemptEncryption=false`，Actions run `50645007759` attempt 2，Delivery UUID 同） |
| 价格 / 地区 | App 免费（$0.00，175/175 地区可用）；Pro 为 `$0.99` 非消耗型内购 |
| 分类 / 分级 / 权利 | FINANCE（主）+ PRODUCTIVITY（次）；4+；`DOES_NOT_USE_THIRD_PARTY_CONTENT` |
| App Privacy | Data Not Collected（已 Publish） |
| App Compliance | Security Assessment：No → Active；AI Generated or Synthetic Content：No → Active（2026-12-20） |
| 元数据 | zh-Hans 名称 16 字符 / 副标题 18 / 关键词 40 / 推广 94 / 描述 1057 字符；en-US 名称 25 / 副标题 28 / 关键词 91 / 推广 157 / 描述 2573 字符 |
| Pages | https://qinjiasu.github.io/ShiftPay/（index / privacy-policy / support / icon.png / .nojekyll） |

## 流水线记录
- ValuesCalc commit `459bb0a`（`[skip ci]`）：签名包加入 `profiles/ShiftPay_AppStore.mobileprovision`（共 17 份描述文件），`release_all.sh` 加入 `ShiftPay → com.qgg.shiftpay`、`ALL_APPS` 加 ShiftPay，并固定 `APPS.txt=ShiftPay` 时构建号 `461`。
- `5b093bc` 触发构建 run `50645007759`：attempt 1 因 `CSVExporter.makeCSV` 调用 `@MainActor` 方法报 1 处错 → 加 `@MainActor`（ShiftPay main `3ca5757`）后 rerun 成功（`UPLOAD SUCCEEDED with no errors, 1 warning`）；`d558554`（`[skip ci]`）复位 `APPS.txt=ValuesCalc`。
- TestFlight：Internal Testers 组 `d0d4e521-2e6f-41df-8ec4-90466003bd0f`（hasAccessToAllBuilds=true，组 builds 回读含 461 VALID）；tester `suiyuangege@139.com`（id `24421395-8672-4858-a845-365332009082`）`INVITED`；截图 `browser/shiftpay-testflight-461-2026-12-20-234531.png`。
- GitHub：`Qinjiasu/ShiftPay` main `3ca5757`，gh-pages `853374a`，Pages 四资源均 HTTP 200。

## 送审前还差
1. 用户真机实测 TestFlight `1.0.0 (461)` 并交回 2–3 张截图（打卡在岗 / 发薪小票 / 多份工作或付费墙）。
2. 上传 6.7\" 截图（zh-Hans + en-US），补 IAP 审核截图（付费墙），把 build 461 与内购 `6849875860` 一并挂进 1.0.0 送审单提交。
