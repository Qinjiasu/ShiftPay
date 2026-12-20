import Foundation

// MARK: - Data models

struct Pause: Codable, Equatable {
    var s: Date
    var e: Date
}

struct Job: Codable, Identifiable, Equatable {
    var id: String
    var name: String
    var color: String
    var rate: Double
    var rest: Int
    var mult: Double
}

struct Shift: Codable, Identifiable, Equatable {
    var id: String
    var jobId: String
    var date: String        // yyyy-MM-dd
    var start: String       // HH:mm
    var end: String         // HH:mm
    var rest: Int
    var mult: Double
    var tip: Double
    var note: String
    var demo: Bool
}

struct ClockState: Codable, Equatable {
    var jobId: String
    var start: Date
    var pauses: [Pause]
    var pausedAt: Date?
}

struct ClockStats: Equatable {
    let job: Job
    let activeSec: Int
    let hours: Double
    let earned: Double
}

enum JobPalette {
    static let colors = ["#C77A1E", "#3B78D8", "#7A5AD6", "#2E8E82", "#C9506A", "#5B8C2A", "#B0568E", "#B8891A"]
    static let rests = [0, 30, 45, 60]
    static let mults: [Double] = [1, 1.5, 2]
    static let currencies = ["$", "¥", "HK$", "£", "€"]
}

enum PeriodMode: String, CaseIterable, Identifiable {
    case week
    case biweek
    case month

    var id: String { rawValue }

    var titleKey: String {
        switch self {
        case .week: return "Week"
        case .biweek: return "Biweek"
        case .month: return "Month"
        }
    }
}

struct PeriodRange: Equatable {
    let start: Date
    let end: Date
    let sStr: String
    let eStr: String
}

struct ShiftCalc: Equatable {
    let span: Int
    let mins: Int
    let hours: Double
    let rate: Double
    let base: Double
    let ot: Double
    let tip: Double
    let gross: Double
    let mult: Double
    let job: Job
}

struct ByJobStat: Equatable, Identifiable {
    var id: String { job.id }
    let job: Job
    let hours: Double
    let gross: Double
    let count: Int
}

struct PaySummary: Equatable {
    var count: Int = 0
    var dayCount: Int = 0
    var hours: Double = 0
    var normalH: Double = 0
    var otH: Double = 0
    var base: Double = 0
    var ot: Double = 0
    var tip: Double = 0
    var gross: Double = 0
    var tax: Double = 0
    var net: Double = 0
    var byJob: [ByJobStat] = []
}

// MARK: - Draft for the settle / edit sheet

enum DraftMode: Equatable {
    case settle
    case edit
}

struct ShiftDraft: Identifiable, Equatable {
    let id = UUID()
    var mode: DraftMode
    var shiftId: String?
    var jobId: String
    var date: Date
    var startTime: Date
    var endTime: Date
    var rest: Int
    var mult: Double
    var tipText: String
    var note: String
}

// MARK: - Date & shift math

enum ShiftMath {
    static var calendar: Calendar { Calendar.current }

    static func pad2(_ n: Int) -> String {
        n < 10 ? "0\(n)" : "\(n)"
    }

    static func iso(_ d: Date) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: d)
        return "\(c.year ?? 0)-\(pad2(c.month ?? 1))-\(pad2(c.day ?? 1))"
    }

    static func parseISO(_ s: String) -> Date {
        let parts = s.split(separator: "-")
        if parts.count == 3,
           let y = Int(parts[0]), let m = Int(parts[1]), let d = Int(parts[2]) {
            var comps = DateComponents()
            comps.year = y
            comps.month = m
            comps.day = d
            if let date = calendar.date(from: comps) { return date }
        }
        return today()
    }

    static func startOfDay(_ d: Date) -> Date {
        calendar.startOfDay(for: d)
    }

    static func addDays(_ d: Date, _ n: Int) -> Date {
        calendar.date(byAdding: .day, value: n, to: startOfDay(d)) ?? d
    }

    static func today() -> Date {
        startOfDay(Date())
    }

    static func mondayOf(_ d: Date) -> Date {
        let weekday = calendar.component(.weekday, from: d) // Sunday = 1
        return addDays(d, -((weekday + 5) % 7))
    }

    static func daysAgoISO(_ n: Int) -> String {
        iso(addDays(today(), -n))
    }

    static func toMin(_ hhmm: String) -> Int {
        let parts = hhmm.split(separator: ":")
        let h = parts.count > 0 ? (Int(parts[0]) ?? 0) : 0
        let m = parts.count > 1 ? (Int(parts[1]) ?? 0) : 0
        return h * 60 + m
    }

    static func fmtHM(_ m: Int) -> String {
        let wrapped = ((m % 1440) + 1440) % 1440
        return "\(pad2(wrapped / 60)):\(pad2(wrapped % 60))"
    }

    static func spanMin(_ a: String, _ b: String) -> Int {
        var d = toMin(b) - toMin(a)
        if d < 0 { d += 1440 }
        return d
    }

    static func fmtClock(_ sec: Int) -> String {
        let s = max(0, sec)
        let h = s / 3600
        let m = (s % 3600) / 60
        let r = s % 60
        return "\(pad2(h)):\(pad2(m)):\(pad2(r))"
    }

    /// "HH:mm" from a DatePicker time value.
    static func hm(_ date: Date) -> String {
        let c = calendar.dateComponents([.hour, .minute], from: date)
        return "\(pad2(c.hour ?? 0)):\(pad2(c.minute ?? 0))"
    }

    static func minutesOfDay(_ date: Date) -> Int {
        let c = calendar.dateComponents([.hour, .minute], from: date)
        return (c.hour ?? 0) * 60 + (c.minute ?? 0)
    }

    /// A date on `day` at the given minutes-from-midnight, for DatePicker bindings.
    static func time(on day: Date, minutes: Int) -> Date {
        let wrapped = ((minutes % 1440) + 1440) % 1440
        let base = startOfDay(day)
        var comps = DateComponents()
        comps.hour = wrapped / 60
        comps.minute = wrapped % 60
        return calendar.date(byAdding: comps, to: base) ?? base
    }

    static func periodRange(mode: PeriodMode, off: Int, today day: Date = Date()) -> PeriodRange {
        let td = startOfDay(day)
        var start: Date
        var end: Date
        switch mode {
        case .week:
            start = addDays(mondayOf(td), off * 7)
            end = addDays(start, 6)
        case .biweek:
            start = addDays(mondayOf(td), -7 + off * 14)
            end = addDays(start, 13)
        case .month:
            let c = calendar.dateComponents([.year, .month], from: td)
            let comps = DateComponents(year: c.year, month: (c.month ?? 1) + off, day: 1)
            start = calendar.date(from: comps) ?? td
            let next = calendar.date(byAdding: .month, value: 1, to: start) ?? start
            end = addDays(next, -1)
        }
        return PeriodRange(start: start, end: end, sStr: iso(start), eStr: iso(end))
    }
}

// MARK: - Display formatting

enum ShiftFormat {
    private static let monthEN = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
    private static let weekdayEN = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
    private static let weekdayZH = ["周日", "周一", "周二", "周三", "周四", "周五", "周六"]

    static func fmtN(_ n: Double) -> String {
        let v = n.isFinite ? n : 0
        return String(format: "%.2f", (v * 100).rounded() / 100)
    }

    static func fmt1(_ n: Double) -> String {
        let v = n.isFinite ? n : 1
        return String(format: "%.1f", v)
    }

    static func money(_ n: Double, currency: String) -> String {
        let v = n.isFinite ? n : 0
        let neg = v < 0
        return (neg ? "-" : "") + currency + fmtN(abs(v))
    }

    static func dayLong(_ d: Date) -> String {
        let c = ShiftMath.calendar.dateComponents([.month, .day, .weekday], from: d)
        let wd = c.weekday ?? 1
        if L10n.isChinese {
            return "\(c.month ?? 1)月\(c.day ?? 1)日 \(weekdayZH[(wd - 1) % 7])"
        }
        return "\(weekdayEN[(wd - 1) % 7]), \(monthEN[((c.month ?? 1) - 1) % 12]) \(c.day ?? 1)"
    }

    static func dateShort(_ d: Date) -> String {
        dayLong(d)
    }

    static func shortDate(_ d: Date) -> String {
        let c = ShiftMath.calendar.dateComponents([.month, .day], from: d)
        return "\(monthEN[((c.month ?? 1) - 1) % 12]) \(c.day ?? 1)"
    }

    static func periodLabel(_ r: PeriodRange, mode: PeriodMode) -> String {
        let cal = ShiftMath.calendar
        let sc = cal.dateComponents([.year, .month, .day], from: r.start)
        let ec = cal.dateComponents([.year, .month, .day], from: r.end)
        let sY = sc.year ?? 0, eY = ec.year ?? 0
        let sM = sc.month ?? 1, eM = ec.month ?? 1
        let sD = sc.day ?? 1, eD = ec.day ?? 1
        if mode == .month {
            if L10n.isChinese { return "\(sY)年\(sM)月" }
            return "\(monthEN[(sM - 1) % 12]) \(sY)"
        }
        if L10n.isChinese {
            let a = "\(sM)月\(sD)日"
            let b = "\(eM)月\(eD)日"
            if sY != eY { return "\(sY)年\(a) – \(eY)年\(b)" }
            return "\(a) – \(b)"
        }
        let a = "\(monthEN[(sM - 1) % 12]) \(sD)"
        let b = "\(monthEN[(eM - 1) % 12]) \(eD)"
        if sY != eY { return "\(a), \(sY) – \(b), \(eY)" }
        return "\(a) – \(b), \(eY)"
    }

    static func periodSub(mode: PeriodMode, off: Int) -> String {
        let base: String
        switch mode {
        case .week: base = L10n.t("Weekly · Mon–Sun")
        case .biweek: base = L10n.t("Biweekly · 14 days")
        case .month: base = L10n.t("Calendar month")
        }
        let rel: String
        if off == 0 { rel = L10n.t("Current") }
        else if off == -1 { rel = L10n.t("Previous") }
        else { rel = L10n.f("%d periods ago", -off) }
        return "\(rel) · \(base)"
    }

    static func multLabel(_ m: Double) -> String {
        let v = m == 0 ? 1 : m
        let name: String
        if v == 1 { name = L10n.t("Regular") }
        else if v == 1.5 { name = L10n.t("Overtime") }
        else { name = L10n.t("Holiday") }
        return "\(fmt1(v))x \(name)"
    }

    static func multShort(_ m: Double) -> String {
        let v = m == 0 ? 1 : m
        let name = v >= 1.95 ? L10n.t("Holiday") : L10n.t("OT")
        return "\(fmt1(v))x \(name)"
    }
}
