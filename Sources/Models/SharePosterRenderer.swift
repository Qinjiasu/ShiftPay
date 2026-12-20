import UIKit

/// 1080×1350 的两张图：工资明细卡（发薪日存档 / 分享）与推荐海报（纯自愿分享，不挂任何解锁条件）。
enum SharePosterRenderer {
    private static func c(_ hex: String, _ alpha: CGFloat = 1) -> UIColor {
        UIColor(hex: hex, alpha: alpha)
    }

    private static let canvas = CGSize(width: 1080, height: 1350)

    // MARK: - 工资明细卡 1080×1350

    static func renderPayCard(summary a: PaySummary, range r: PeriodRange, mode: PeriodMode,
                              tax: Int, currency: String) -> UIImage {
        let en = !L10n.isChinese
        return ImageUtil.render(size: canvas, scale: 1) { ctx, _ in
            let full = CGRect(x: 0, y: 0, width: 1080, height: 1350)
            ImageUtil.linearGradient(ctx, rect: full, colors: [c("0F3D39"), c("0E7A6C")], locations: [0, 1])
            ctx.saveGState()
            ctx.setFillColor(c("FFFFFF", 0.07).cgColor)
            ctx.fillEllipse(in: CGRect(x: 1040 - 280, y: 40 - 280, width: 560, height: 560))
            ctx.fillEllipse(in: CGRect(x: 20 - 240, y: 1320 - 240, width: 480, height: 480))
            ctx.restoreGState()
            ImageUtil.fillRounded(ctx, CGRect(x: 52, y: 56, width: 976, height: 1238), radius: 46, color: c("F7F2E6"))

            // header
            ImageUtil.fillRounded(ctx, CGRect(x: 108, y: 104, width: 72, height: 72), radius: 20, color: c("0E7A6C"))
            ctx.saveGState()
            ctx.setStrokeColor(c("F7F2E6").cgColor)
            ctx.setLineWidth(6)
            ctx.setLineCap(.round)
            ctx.setLineJoin(.round)
            ctx.strokeEllipse(in: CGRect(x: 144 - 21, y: 140 - 21, width: 42, height: 42))
            ctx.move(to: CGPoint(x: 144, y: 128))
            ctx.addLine(to: CGPoint(x: 144, y: 141))
            ctx.addLine(to: CGPoint(x: 154, y: 147))
            ctx.strokePath()
            ctx.restoreGState()

            ImageUtil.drawText("ShiftPay", in: ctx, x: 198, y: 136,
                               font: ImageUtil.makeFont(size: 40, weight: .heavy), color: c("132A28"))
            ImageUtil.drawText(en ? "Pay detail card" : "工资明细卡", in: ctx, x: 198, y: 172,
                               font: ImageUtil.makeFont(size: 24, weight: .medium), color: c("5E7471"))

            let plabel = ShiftFormat.periodLabel(r, mode: mode)
            ImageUtil.drawText(plabel, in: ctx, x: 972, y: 132,
                               font: ImageUtil.fittedFont(plabel, maxWidth: 430, size: 32, weight: .bold),
                               color: c("132A28"), align: .right)
            let cntText = en ? "\(a.count) shifts · \(a.dayCount) days" : "\(a.count) 班 · \(a.dayCount) 天"
            ImageUtil.drawText(cntText, in: ctx, x: 972, y: 172,
                               font: ImageUtil.makeFont(size: 24, weight: .medium), color: c("5E7471"), align: .right)

            // net
            ImageUtil.drawText(en ? "Est. take-home pay" : "预计到手实发", in: ctx, x: 108, y: 250,
                               font: ImageUtil.makeFont(size: 28, weight: .semibold), color: c("5E7471"))
            let netTxt = ShiftFormat.money(a.net, currency: currency)
            ImageUtil.drawText(netTxt, in: ctx, x: 108, y: 378,
                               font: ImageUtil.fittedFont(netTxt, maxWidth: 850, size: 118, weight: .heavy, monospaced: true),
                               color: c("0A5D53"))
            ImageUtil.dashedLine(ctx, from: 108, to: 972, y: 426, color: c("CFC5AE"))

            // hours boxes
            let boxes: [(String, String)] = [
                (en ? "Total hours" : "总工时", String(format: "%.2f h", a.hours)),
                (en ? "Regular" : "正常工时", String(format: "%.2f h", a.normalH)),
                (en ? "OT / premium" : "加班/倍率", String(format: "%.2f h", a.otH)),
            ]
            for (i, box) in boxes.enumerated() {
                let bx = 108 + CGFloat(i) * 294
                let by: CGFloat = 452
                ImageUtil.fillRounded(ctx, CGRect(x: bx, y: by, width: 276, height: 112), radius: 22, color: c("EFE8D6"))
                ImageUtil.drawText(box.0, in: ctx, x: bx + 24, y: by + 36,
                                   font: ImageUtil.makeFont(size: 22, weight: .semibold), color: c("5E7471"))
                ImageUtil.drawText(box.1, in: ctx, x: bx + 24, y: by + 82,
                                   font: ImageUtil.makeFont(size: 38, weight: .heavy, monospaced: true), color: c("132A28"))
            }

            // rows
            let rows: [(String, String)] = [
                (en ? "Base pay" : "基础薪资", ShiftFormat.money(a.base, currency: currency)),
                (en ? "Overtime premium" : "加班费", ShiftFormat.money(a.ot, currency: currency)),
                (en ? "Tips / allowance" : "小费 / 补贴", ShiftFormat.money(a.tip, currency: currency)),
                (en ? "Gross pay" : "税前合计", ShiftFormat.money(a.gross, currency: currency)),
            ]
            for (idx, row) in rows.enumerated() {
                let y = 612 + CGFloat(idx) * 54 + 40
                let strong = idx == 3
                ImageUtil.drawText(row.0, in: ctx, x: 108, y: y,
                                   font: ImageUtil.makeFont(size: 30, weight: strong ? .bold : .medium),
                                   color: strong ? c("132A28") : c("3D5350"))
                ImageUtil.drawText(row.1, in: ctx, x: 972, y: y,
                                   font: ImageUtil.makeFont(size: 32, weight: strong ? .heavy : .semibold, monospaced: true),
                                   color: c("132A28"), align: .right)
            }
            ImageUtil.dashedLine(ctx, from: 108, to: 972, y: 852, color: c("CFC5AE"))

            ImageUtil.drawText(en ? "Est. tax rate" : "估算税率", in: ctx, x: 108, y: 908,
                               font: ImageUtil.makeFont(size: 30, weight: .medium), color: c("3D5350"))
            ImageUtil.drawText("\(tax)%", in: ctx, x: 972, y: 908,
                               font: ImageUtil.makeFont(size: 32, weight: .semibold, monospaced: true),
                               color: c("132A28"), align: .right)
            ImageUtil.drawText(en ? "Est. tax" : "预估税", in: ctx, x: 108, y: 960,
                               font: ImageUtil.makeFont(size: 30, weight: .medium), color: c("3D5350"))
            ImageUtil.drawText("-" + ShiftFormat.money(a.tax, currency: currency), in: ctx, x: 972, y: 960,
                               font: ImageUtil.makeFont(size: 32, weight: .semibold, monospaced: true),
                               color: c("BF4238"), align: .right)

            // by job, up to 3
            for (k, bj) in a.byJob.prefix(3).enumerated() {
                let yy = 1020 + CGFloat(k) * 40
                ImageUtil.fillRounded(ctx, CGRect(x: 108, y: yy - 22, width: 16, height: 16), radius: 5, color: UIColor(hex: bj.job.color))
                ImageUtil.drawText(bj.job.name, in: ctx, x: 138, y: yy - 14,
                                   font: ImageUtil.fittedFont(bj.job.name, maxWidth: 520, size: 26, weight: .semibold),
                                   color: c("3D5350"))
                let detail = String(format: "%.2f h · ", bj.hours) + ShiftFormat.money(bj.gross, currency: currency)
                ImageUtil.drawText(detail, in: ctx, x: 972, y: yy - 14,
                                   font: ImageUtil.makeFont(size: 26, weight: .semibold, monospaced: true),
                                   color: c("132A28"), align: .right)
            }

            ImageUtil.dashedLine(ctx, from: 108, to: 972, y: 1160, color: c("CFC5AE"))
            ImageUtil.drawText("ShiftPay · @Qgg1688 · x.com/Qgg1688", in: ctx, x: 108, y: 1214,
                               font: ImageUtil.makeFont(size: 24, weight: .medium), color: c("5E7471"))
            ImageUtil.drawText((en ? "Offline · " : "离线生成 · ") + r.sStr + " – " + r.eStr, in: ctx, x: 972, y: 1214,
                               font: ImageUtil.makeFont(size: 24, weight: .medium), color: c("5E7471"), align: .right)
        }
    }

    // MARK: - 推荐海报 1080×1350

    static func renderSharePoster() -> UIImage {
        let en = !L10n.isChinese
        return ImageUtil.render(size: canvas, scale: 1) { ctx, _ in
            let full = CGRect(x: 0, y: 0, width: 1080, height: 1350)
            ImageUtil.linearGradient(ctx, rect: full, colors: [c("0B3835"), c("128574")], locations: [0, 1])
            ctx.saveGState()
            ctx.setFillColor(c("FFFFFF", 0.06).cgColor)
            ctx.fillEllipse(in: CGRect(x: 1010 - 330, y: 150 - 330, width: 660, height: 660))
            ctx.fillEllipse(in: CGRect(x: 40 - 260, y: 1280 - 260, width: 520, height: 520))
            ctx.restoreGState()

            // clock
            let cx: CGFloat = 540
            let cy: CGFloat = 262
            let radius: CGFloat = 112
            ctx.saveGState()
            ctx.setStrokeColor(c("FFFFFF", 0.16).cgColor)
            ctx.setLineWidth(2)
            ctx.strokeEllipse(in: CGRect(x: cx - radius - 34, y: cy - radius - 34, width: (radius + 34) * 2, height: (radius + 34) * 2))
            ctx.setStrokeColor(c("F2B441").cgColor)
            ctx.setLineWidth(15)
            ctx.strokeEllipse(in: CGRect(x: cx - radius, y: cy - radius, width: radius * 2, height: radius * 2))
            ctx.setStrokeColor(c("FFFFFF", 0.55).cgColor)
            ctx.setLineWidth(5)
            ctx.setLineCap(.round)
            for i in 0..<12 {
                let ang = Double(i) * Double.pi / 6
                let r1 = radius - 24
                let r2 = radius - 13
                ctx.move(to: CGPoint(x: cx + CGFloat(sin(ang)) * r1, y: cy - CGFloat(cos(ang)) * r1))
                ctx.addLine(to: CGPoint(x: cx + CGFloat(sin(ang)) * r2, y: cy - CGFloat(cos(ang)) * r2))
                ctx.strokePath()
            }
            ctx.setStrokeColor(c("FFFFFF").cgColor)
            ctx.setLineWidth(10)
            ctx.move(to: CGPoint(x: cx, y: cy))
            ctx.addLine(to: CGPoint(x: cx + CGFloat(sin(Double.pi / 6)) * 78, y: cy - CGFloat(cos(Double.pi / 6)) * 78))
            ctx.strokePath()
            ctx.setLineWidth(12)
            ctx.move(to: CGPoint(x: cx, y: cy))
            ctx.addLine(to: CGPoint(x: cx - CGFloat(sin(Double.pi / 3)) * 54, y: cy - CGFloat(cos(Double.pi / 3)) * 54))
            ctx.strokePath()
            ctx.setFillColor(c("F2B441").cgColor)
            ctx.fillEllipse(in: CGRect(x: cx - 13, y: cy - 13, width: 26, height: 26))
            ctx.restoreGState()

            ImageUtil.drawText("ShiftPay", in: ctx, x: 540, y: 488,
                               font: ImageUtil.makeFont(size: 132, weight: .heavy), color: c("FFFFFF"), align: .center)
            let sub = en ? "Timesheet & paycheck, sorted" : "工时工资本 · 打卡算薪 · 发薪对账"
            ImageUtil.drawText(sub, in: ctx, x: 540, y: 556,
                               font: ImageUtil.fittedFont(sub, maxWidth: 900, size: 38, weight: .medium),
                               color: c("FFFFFF", 0.86), align: .center)

            let feats: [String] = en
                ? ["One-tap clock in · live earnings", "Overtime, tips & breaks auto-calculated",
                   "Paycheck recap · CSV & pay card", "Multiple jobs · 100% offline"]
                : ["一键打卡 · 实时算本班已赚", "加班倍率 / 小费 / 扣休 自动计算",
                   "发薪对账 · 导出 CSV 与工资明细卡", "多份工作 · 纯本地离线"]
            for (k, feat) in feats.enumerated() {
                let yy = 634 + CGFloat(k) * 102
                ImageUtil.fillRounded(ctx, CGRect(x: 110, y: yy - 2, width: 860, height: 88), radius: 24, color: c("FFFFFF", 0.10))
                ctx.saveGState()
                ctx.setFillColor(c("F2B441").cgColor)
                ctx.fillEllipse(in: CGRect(x: 160 - 22, y: yy + 42 - 22, width: 44, height: 44))
                ctx.setStrokeColor(c("0B3835").cgColor)
                ctx.setLineWidth(5)
                ctx.setLineCap(.round)
                ctx.setLineJoin(.round)
                ctx.move(to: CGPoint(x: 150, y: yy + 42))
                ctx.addLine(to: CGPoint(x: 157, y: yy + 49))
                ctx.addLine(to: CGPoint(x: 171, y: yy + 34))
                ctx.strokePath()
                ctx.restoreGState()
                ImageUtil.drawText(feat, in: ctx, x: 198, y: yy + 42,
                                   font: ImageUtil.fittedFont(feat, maxWidth: 700, size: 34, weight: .semibold),
                                   color: c("FFFFFF"))
            }

            ImageUtil.fillRounded(ctx, CGRect(x: 110, y: 1122, width: 860, height: 92), radius: 46, color: c("F2B441"))
            let ptxt = en ? "$0.99 one-time · No ads · No subscriptions" : "$0.99 终身买断 · 无广告 · 无订阅"
            ImageUtil.drawText(ptxt, in: ctx, x: 540, y: 1168,
                               font: ImageUtil.fittedFont(ptxt, maxWidth: 770, size: 38, weight: .heavy),
                               color: c("132A28"), align: .center)
            ImageUtil.drawText("@Qgg1688 on X · x.com/Qgg1688", in: ctx, x: 540, y: 1288,
                               font: ImageUtil.makeFont(size: 32, weight: .medium), color: c("FFFFFF", 0.82), align: .center)
        }
    }
}
