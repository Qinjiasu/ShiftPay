import SwiftUI
import UIKit

/// ShiftPay 的「打卡机小票 × 便利店暖灯」配色，与已验收的 Mini-App 一一对应。
/// 白天是暖纸色时间卡纸 + 松石绿主色 + 琥珀色「正在计时」灯；夜里是同一本小票在灯下调暗。
enum Theme {
    // 背景 / 卡片
    static var paper: Color { .adaptive(light: "F5F0E4", dark: "0E1615") }
    static var paper2: Color { .adaptive(light: "EDE5D2", dark: "13201E") }
    static var card: Color { .adaptive(light: "FFFFFF", dark: "162624") }
    static var card2: Color { .adaptive(light: "FAF6EC", dark: "1C2F2C") }
    static var fill: Color { .adaptive(light: "1B2B29", dark: "F3EFE3", lightAlpha: 0.06, darkAlpha: 0.07) }
    static var fill2: Color { .adaptive(light: "1B2B29", dark: "F3EFE3", lightAlpha: 0.11, darkAlpha: 0.13) }
    static var sheet: Color { .adaptive(light: "F5F0E4", dark: "0E1615") }

    // 墨色
    static var ink: Color { .adaptive(light: "1B2B29", dark: "F3EFE3") }
    static var ink2: Color { .adaptive(light: "3D5350", dark: "CBD5D0") }
    static var muted: Color { .adaptive(light: "5F736F", dark: "93A6A2") }
    static var faint: Color { .adaptive(light: "8A9B97", dark: "6F8280") }
    static var line: Color { .adaptive(light: "1B2B29", dark: "F3EFE3", lightAlpha: 0.15, darkAlpha: 0.17) }
    static var line2: Color { .adaptive(light: "1B2B29", dark: "F3EFE3", lightAlpha: 0.07, darkAlpha: 0.08) }

    // 主色：松石绿
    static var accent: Color { .adaptive(light: "0E7A6C", dark: "3FC9B5") }
    static var accentDeep: Color { .adaptive(light: "0A5D53", dark: "6FE0CF") }
    static var accentSoft: Color { .adaptive(light: "0E7A6C", dark: "3FC9B5", lightAlpha: 0.11, darkAlpha: 0.15) }
    static var accentLine: Color { .adaptive(light: "0E7A6C", dark: "3FC9B5", lightAlpha: 0.55, darkAlpha: 0.55) }
    static var onAccent: Color { .adaptive(light: "FFFFFF", dark: "05211D") }

    // 琥珀（正在计时 / Pro）
    static var amber: Color { .adaptive(light: "F2B441", dark: "F2B441") }
    static var amberInk: Color { .adaptive(light: "8A5206", dark: "F5BD58") }
    static var amberSoft: Color { .adaptive(light: "F2B441", dark: "F2B441", lightAlpha: 0.22, darkAlpha: 0.15) }
    static var onAmber: Color { .adaptive(light: "3B2603", dark: "241903") }

    // 语义色
    static var danger: Color { .adaptive(light: "BF4238", dark: "F2837A") }
    static var dangerDeep: Color { .adaptive(light: "9E3028", dark: "F5A39B") }
    static var dangerSoft: Color { .adaptive(light: "BF4238", dark: "F2837A", lightAlpha: 0.12, darkAlpha: 0.15) }
    static var good: Color { .adaptive(light: "0A6B4F", dark: "5BD9AE") }
    static var gold: Color { .adaptive(light: "B07A12", dark: "F2B84B") }
    static var proGold: Color { .adaptive(light: "D99A1E", dark: "F2B84B") }
    static var proText: Color { .fixed("FFF8F5") }
    static var onGold: Color { .fixed("241D14") }

    static var accentGradient: LinearGradient {
        LinearGradient(colors: [Color(hex: "129181"), Color(hex: "0A5D53")],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    static var accentGradientDark: LinearGradient {
        LinearGradient(colors: [Color(hex: "59DAC7"), Color(hex: "2DAE9C")],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    /// 付费墙英雄卡：深松绿到松石绿的渐变。
    static var proGradient: LinearGradient {
        LinearGradient(colors: [Color(hex: "0B3835"), Color(hex: "0E5A51"), Color(hex: "128574")],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    static var goldGradient: LinearGradient {
        LinearGradient(colors: [Color(hex: "F5C25B"), Color(hex: "DE9A24")],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    static let corner: CGFloat = 22

    static func display(_ size: CGFloat, weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }

    static func text(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight)
    }

    static func mono(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }

    /// 首页背后的暖光：右上松石绿柔光、左下琥珀柔光。
    static var pageGlow: some View {
        ZStack {
            RadialGradient(colors: [Theme.accentSoft, .clear], center: UnitPoint(x: 0.92, y: 0.0),
                           startRadius: 10, endRadius: 340)
            RadialGradient(colors: [Theme.amberSoft, .clear], center: UnitPoint(x: 0.0, y: 0.92),
                           startRadius: 10, endRadius: 300)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}
