# 工资记账（iOS）

一个只记录「每天赚了多少 / 花了多少」的 iOS App。原生 SwiftUI + SwiftData，数据只存本地，支持 CSV / JSON 导出。

## 功能

- 按天记一笔收入或支出，带分类和备注
- 当天汇总（收入 / 支出 / 结余），按月账本查看
- 月度预算提醒 + 每日收支柱状图 + 支出分类排行
- 4 位数字应用锁（SHA256 + 随机盐，不存明文）
- 全量明细导出 CSV / JSON

## 技术选择

- 原生 SwiftUI + SwiftData：iOS 17+，无第三方依赖，Windows 侧可写源码，Mac + Xcode 编译
- 金额以 Int64「分」存储，展示时才格式化为元，避免浮点误差
- 时区统一用设备当前时区，跨日边界一致

## 在 Mac 上编译

方式 A：用 XcodeGen 生成工程（推荐，无需手工改配置）

```bash
cd 工资记账
brew install xcodegen
xcodegen generate
open 工资记账.xcodeproj
```

在 Xcode 里选模拟器或你的 iPhone 作为目标，设置 Signing 的 Team 后点 Run。

方式 B：直接在 Xcode 新建 iOS App 项目（Product Name `工资记账`，Interface SwiftUI，Storage SwiftData，Deployment Target iOS 17），然后把本目录 `工资记账/` 下的 Swift 文件拖进去，删除模板自带的 `Item.swift` 即可。

## 已知边界

- 应用锁是「防随手打开」级别，4 位密码强度有限；更高要求应改用 Keychain + 生物识别。
- 本 App 不做云同步；删除 App 会删除数据，请定期用导出功能备份。
- Budget、分类都是自由文本，未做分类管理页；第一版保持最小实现。
