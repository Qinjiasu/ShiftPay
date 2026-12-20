import Foundation

/// 应用里所有对外的地址，集中一处，方便核对。
enum AppLinks {
    static let xProfile = "https://x.com/Qgg1688"
    static let site = "https://qinjiasu.github.io/ShiftPay/"
    static let privacy = "https://qinjiasu.github.io/ShiftPay/privacy-policy.html"
    static let support = "https://qinjiasu.github.io/ShiftPay/support.html"
    static let mail = "gegesuiyuan@gmail.com"

    /// App Store 上的数字 ID（App Store Connect 建档后填入）。
    static let appStoreID = "6849875900"

    static var mailto: URL? {
        URL(string: "mailto:\(mail)?subject=ShiftPay%20Feedback")
    }

    static var xURL: URL? { URL(string: xProfile) }
    static var siteURL: URL? { URL(string: site) }
    static var privacyURL: URL? { URL(string: privacy) }
    static var supportURL: URL? { URL(string: support) }
    static var ratingURL: URL? {
        URL(string: "https://apps.apple.com/app/id\(appStoreID)?action=write-review")
    }
    static var storeURL: URL? {
        URL(string: "https://apps.apple.com/app/id\(appStoreID)")
    }
}

/// 推荐给朋友的固定文案：讲清 App 能做什么，附作者的 𝕏。
/// 分享永远是自愿的：不分享也照旧能用全部功能。
enum Invite {
    static var message: String {
        if L10n.isChinese {
            return """
            ShiftPay 工时工资本：一键打卡记班，自动算加班倍率、小费和税后到手；发薪对账能导出 CSV 和工资明细卡。纯本地离线、无广告、$0.99 终身买断。
            作者 𝕏 @Qgg1688：https://x.com/Qgg1688
            """
        }
        return """
        ShiftPay — clock in with one tap, auto-calculate overtime, tips and take-home pay, then export a CSV statement or pay card on payday. 100% offline, no ads, $0.99 one-time.
        By @Qgg1688 on X: https://x.com/Qgg1688
        """
    }
}
