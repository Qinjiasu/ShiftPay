import Foundation

/// 导出 UTF-8 BOM 的 CSV 工资对账单：Excel / Numbers 直接打开不乱码，含每班明细与汇总。
enum CSVExporter {
    static func cell(_ v: String) -> String {
        if v.contains(",") || v.contains("\"") || v.contains("\r") || v.contains("\n") {
            return "\"" + v.replacingOccurrences(of: "\"", with: "\"\"") + "\""
        }
        return v
    }

    @MainActor
    static func makeCSV(_ result: (list: [Shift], summary: PaySummary), range: PeriodRange,
                        tax: Int, store: ShiftStore) -> String {
        let zh = L10n.isChinese
        let list = result.list
        let a = result.summary
        let head = zh
            ? ["周期", "工作", "日期", "上班", "下班", "扣休(分钟)", "倍率", "工时(h)", "时薪", "基础薪资", "加班费", "小费/补贴", "本班合计", "备注"]
            : ["Period", "Job", "Date", "Start", "End", "Break(min)", "Multiplier", "Hours", "Rate", "Base pay", "OT premium", "Tips/Allowance", "Shift total", "Note"]
        var lines: [String] = [head.map(cell).joined(separator: ",")]

        let sorted = list.sorted { p, q in
            if p.date != q.date { return p.date < q.date }
            return ShiftMath.toMin(p.start) < ShiftMath.toMin(q.start)
        }
        for s in sorted {
            let c = store.shiftCalc(s)
            let row: [String] = [
                range.sStr + "~" + range.eStr,
                c.job.name,
                s.date,
                s.start,
                s.end,
                String(max(0, s.rest)),
                ShiftFormat.fmt1(c.mult) + "x",
                String(format: "%.2f", c.hours),
                ShiftFormat.fmtN(c.rate),
                ShiftFormat.fmtN(c.base),
                ShiftFormat.fmtN(c.ot),
                ShiftFormat.fmtN(c.tip),
                ShiftFormat.fmtN(c.gross),
                s.note,
            ]
            lines.append(row.map(cell).joined(separator: ","))
        }
        lines.append("")

        let sh = zh
            ? ["汇总", "总工时(h)", "正常工时(h)", "加班/倍率工时(h)", "基础薪资", "加班费", "小费/补贴", "税前合计", "税率(%)", "预估税", "预计到手", "班次数"]
            : ["Summary", "Total hours", "Regular hours", "OT/premium hours", "Base pay", "OT premium", "Tips/Allowance", "Gross", "Tax rate(%)", "Est. tax", "Take-home", "Shifts"]
        let sv: [String] = [
            "",
            String(format: "%.2f", a.hours),
            String(format: "%.2f", a.normalH),
            String(format: "%.2f", a.otH),
            ShiftFormat.fmtN(a.base),
            ShiftFormat.fmtN(a.ot),
            ShiftFormat.fmtN(a.tip),
            ShiftFormat.fmtN(a.gross),
            String(tax),
            ShiftFormat.fmtN(a.tax),
            ShiftFormat.fmtN(a.net),
            String(a.count),
        ]
        lines.append(sh.map(cell).joined(separator: ","))
        lines.append(sv.map(cell).joined(separator: ","))
        lines.append("")
        let stamp = ISO8601DateFormatter().string(from: Date())
        lines.append((zh ? "生成时间," : "Generated,") + stamp)
        lines.append("ShiftPay,@Qgg1688,https://x.com/Qgg1688")
        return "\u{FEFF}" + lines.joined(separator: "\r\n") + "\r\n"
    }
}
