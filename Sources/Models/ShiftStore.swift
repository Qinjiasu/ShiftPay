import Combine
import Foundation

/// 全部班次、工作、计时与设置都保存在本机 UserDefaults（JSON），纯本地离线。
@MainActor
final class ShiftStore: ObservableObject {
    static let shared = ShiftStore()

    private enum Keys {
        static let jobs = "shiftpay.jobs"
        static let shifts = "shiftpay.shifts"
        static let def = "shiftpay.def"
        static let clock = "shiftpay.clock"
        static let cur = "shiftpay.cur"
        static let tax = "shiftpay.tax"
    }

    @Published private(set) var jobs: [Job] = []
    @Published private(set) var shifts: [Shift] = []
    @Published private(set) var defaultJobID: String = ""
    @Published private(set) var clock: ClockState? = nil
    @Published private(set) var taxRate: Int = 10
    @Published private(set) var currency: String = "$"
    @Published private(set) var now: Date = Date()

    private let defaults = UserDefaults.standard
    private var timer: Timer?

    init() {
        load()
        let t = Timer(timeInterval: 0.5, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.now = Date()
            }
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    // MARK: - Load / seed / save

    private func load() {
        let decoder = JSONDecoder()
        var didSeed = false
        if let data = defaults.data(forKey: Keys.jobs),
           let saved = try? decoder.decode([Job].self, from: data), !saved.isEmpty {
            jobs = saved
        } else {
            seedData()
            didSeed = true
        }
        if let data = defaults.data(forKey: Keys.shifts),
           let saved = try? decoder.decode([Shift].self, from: data) {
            shifts = saved
        } else if !didSeed {
            shifts = []
            saveShifts()
        }
        let savedDef = defaults.string(forKey: Keys.def) ?? ""
        if jobs.contains(where: { $0.id == savedDef }) {
            defaultJobID = savedDef
        } else if let first = jobs.first {
            defaultJobID = first.id
            defaults.set(first.id, forKey: Keys.def)
        }
        if let data = defaults.data(forKey: Keys.clock),
           let saved = try? decoder.decode(ClockState.self, from: data) {
            if jobs.contains(where: { $0.id == saved.jobId }), !saved.start.timeIntervalSince1970.isNaN {
                clock = saved
            }
        }
        let storedCur = defaults.string(forKey: Keys.cur) ?? "$"
        currency = JobPalette.currencies.contains(storedCur) ? storedCur : "$"
        if defaults.object(forKey: Keys.tax) != nil {
            taxRate = min(40, max(0, defaults.integer(forKey: Keys.tax)))
        } else {
            taxRate = 10
        }
    }

    private func seedData() {
        jobs = [
            Job(id: "j1", name: "Morning Brew Café", color: JobPalette.colors[0], rate: 16.5, rest: 30, mult: 1),
            Job(id: "j2", name: "Lumen Retail", color: JobPalette.colors[1], rate: 15, rest: 30, mult: 1.5),
            Job(id: "j3", name: "Studio Nine", color: JobPalette.colors[2], rate: 22, rest: 0, mult: 2),
        ]
        defaultJobID = "j1"
        shifts = makeDemoShifts()
        saveJobs()
        saveShifts()
        defaults.set(defaultJobID, forKey: Keys.def)
    }

    private struct DemoDef {
        let jobId: String
        let off: Int
        let start: String
        let end: String
        let rest: Int
        let mult: Double
        let tip: Double
        let note: String
    }

    private func makeDemoShifts() -> [Shift] {
        let defs: [DemoDef] = [
            DemoDef(jobId: "j1", off: 1, start: "08:30", end: "16:30", rest: 30, mult: 1.5, tip: 18.5, note: "早班高峰 · 忙到飞起"),
            DemoDef(jobId: "j2", off: 2, start: "17:00", end: "22:30", rest: 30, mult: 1, tip: 0, note: "闭店班"),
            DemoDef(jobId: "j1", off: 4, start: "07:00", end: "15:00", rest: 30, mult: 1, tip: 12, note: "常规早班"),
            DemoDef(jobId: "j2", off: 7, start: "16:00", end: "21:00", rest: 30, mult: 1, tip: 0, note: "晚班补位"),
            DemoDef(jobId: "j3", off: 15, start: "10:00", end: "16:00", rest: 0, mult: 2, tip: 25, note: "活动拍摄 · 双倍"),
        ]
        return defs.enumerated().map { index, d in
            Shift(id: "demo-\(index + 1)", jobId: job(d.jobId) != nil ? d.jobId : (jobs.first?.id ?? "j1"),
                  date: ShiftMath.daysAgoISO(d.off), start: d.start, end: d.end, rest: d.rest,
                  mult: d.mult, tip: d.tip, note: d.note, demo: true)
        }
    }

    private func saveJobs() {
        if let data = try? JSONEncoder().encode(jobs) {
            defaults.set(data, forKey: Keys.jobs)
        }
    }

    private func saveShifts() {
        if let data = try? JSONEncoder().encode(shifts) {
            defaults.set(data, forKey: Keys.shifts)
        }
    }

    private func saveClock() {
        if let clock, let data = try? JSONEncoder().encode(clock) {
            defaults.set(data, forKey: Keys.clock)
        } else {
            defaults.removeObject(forKey: Keys.clock)
        }
    }

    // MARK: - Lookups

    func job(_ id: String) -> Job? {
        jobs.first { $0.id == id }
    }

    func shift(_ id: String) -> Shift? {
        shifts.first { $0.id == id }
    }

    var defaultJob: Job? {
        job(defaultJobID) ?? jobs.first
    }

    var isRunning: Bool { clock != nil }

    var isPaused: Bool { clock?.pausedAt != nil }

    var demoCount: Int { shifts.filter { $0.demo }.count }

    // MARK: - Calculation

    func shiftCalc(_ s: Shift) -> ShiftCalc {
        let fallback = Job(id: s.jobId, name: "—", color: "889999", rate: 0, rest: 0, mult: 1)
        let j = job(s.jobId) ?? fallback
        let span = ShiftMath.spanMin(s.start, s.end)
        let rest = max(0, s.rest)
        let mins = max(0, span - rest)
        let hours = Double(mins) / 60
        let mult = s.mult == 0 ? 1 : s.mult
        let base = hours * j.rate
        let ot = base * (mult - 1)
        let tip = max(0, s.tip)
        let gross = base + ot + tip
        return ShiftCalc(span: span, mins: mins, hours: hours, rate: j.rate, base: base, ot: ot,
                         tip: tip, gross: gross, mult: mult, job: j)
    }

    func clockStats(at date: Date) -> ClockStats? {
        guard let c = clock, let j = job(c.jobId) ?? jobs.first else { return nil }
        var pausedMs: TimeInterval = 0
        for p in c.pauses {
            pausedMs += max(0, p.e.timeIntervalSince(p.s))
        }
        let eff = c.pausedAt ?? date
        let wallMs = max(0, eff.timeIntervalSince(c.start))
        let activeMs = max(0, wallMs - pausedMs)
        let pausedMin = pausedMs / 60000
        let restDue = max(0, Double(j.rest) - pausedMin)
        let paidMin = max(0, activeMs / 60000 - restDue)
        let hours = paidMin / 60
        let mult = j.mult == 0 ? 1 : j.mult
        let earned = hours * j.rate * mult
        return ClockStats(job: j, activeSec: Int(activeMs / 1000), hours: hours, earned: earned)
    }

    func summarize(range: PeriodRange, tax: Int) -> (list: [Shift], summary: PaySummary) {
        let list = shifts.filter { $0.date >= range.sStr && $0.date <= range.eStr }
        var a = PaySummary()
        a.count = list.count
        var days = Set<String>()
        var stats: [String: (job: Job, hours: Double, gross: Double, count: Int)] = [:]
        for s in list {
            let c = shiftCalc(s)
            a.hours += c.hours
            if c.mult > 1 { a.otH += c.hours } else { a.normalH += c.hours }
            a.base += c.base
            a.ot += c.ot
            a.tip += c.tip
            a.gross += c.gross
            days.insert(s.date)
            let jid = job(s.jobId) != nil ? s.jobId : (jobs.first?.id ?? "none")
            let j = job(jid) ?? c.job
            var entry = stats[jid] ?? (job: j, hours: 0, gross: 0, count: 0)
            entry.hours += c.hours
            entry.gross += c.gross
            entry.count += 1
            stats[jid] = entry
        }
        a.dayCount = days.count
        a.tax = a.gross * Double(tax) / 100
        a.net = a.gross - a.tax
        a.byJob = stats.values.map { ByJobStat(job: $0.job, hours: $0.hours, gross: $0.gross, count: $0.count) }
            .sorted { $0.gross > $1.gross }
        return (list, a)
    }

    // MARK: - Clock actions

    func clockIn() {
        guard let j = defaultJob else { return }
        let state = ClockState(jobId: j.id, start: Date(), pauses: [], pausedAt: nil)
        clock = state
        saveClock()
        now = Date()
    }

    func togglePause() {
        guard var c = clock else { return }
        let t = Date()
        if let pausedAt = c.pausedAt {
            c.pauses.append(Pause(s: pausedAt, e: t))
            c.pausedAt = nil
        } else {
            c.pausedAt = t
        }
        clock = c
        saveClock()
        now = t
    }

    func selectDefaultJob(_ id: String) {
        guard !isRunning, job(id) != nil else { return }
        defaultJobID = id
        defaults.set(id, forKey: Keys.def)
    }

    /// 下班结算的预填草稿（与 Mini-App 的 openSettle 一致）。
    func settleDraft() -> ShiftDraft? {
        guard let c = clock, let j = job(c.jobId) ?? jobs.first else { return nil }
        let endTs = Date()
        var pausedMs: TimeInterval = 0
        for p in c.pauses { pausedMs += max(0, p.e.timeIntervalSince(p.s)) }
        if let pausedAt = c.pausedAt { pausedMs += max(0, endTs.timeIntervalSince(pausedAt)) }
        let pausedMin = Int((pausedMs / 60000).rounded())
        let startM = ShiftMath.minutesOfDay(c.start)
        var endM = ShiftMath.minutesOfDay(endTs)
        if endTs.timeIntervalSince(c.start) < 60000 && startM == endM {
            endM = (endM + 1) % 1440
        }
        var rawRest = max(j.rest, pausedMin)
        let span = ShiftMath.spanMin(ShiftMath.fmtHM(startM), ShiftMath.fmtHM(endM))
        if span <= rawRest {
            rawRest = min(pausedMin, max(0, span - 1))
        }
        let day = ShiftMath.startOfDay(c.start)
        return ShiftDraft(mode: .settle, shiftId: nil, jobId: j.id, date: day,
                          startTime: ShiftMath.time(on: day, minutes: startM),
                          endTime: ShiftMath.time(on: day, minutes: endM),
                          rest: rawRest, mult: j.mult == 0 ? 1 : j.mult, tipText: "", note: "")
    }

    func editDraft(for s: Shift) -> ShiftDraft {
        let day = ShiftMath.parseISO(s.date)
        return ShiftDraft(mode: .edit, shiftId: s.id, jobId: s.jobId, date: day,
                          startTime: ShiftMath.time(on: day, minutes: ShiftMath.toMin(s.start)),
                          endTime: ShiftMath.time(on: day, minutes: ShiftMath.toMin(s.end)),
                          rest: max(0, s.rest), mult: s.mult == 0 ? 1 : s.mult,
                          tipText: s.tip > 0 ? ShiftFormat.fmtN(s.tip) : "", note: s.note)
    }

    /// Draft validation & preview numbers.
    func draftCalc(_ d: ShiftDraft) -> (hours: Double, base: Double, ot: Double, tip: Double, gross: Double, rate: Double, mult: Double)? {
        guard let j = job(d.jobId) ?? jobs.first else { return nil }
        let sp = ShiftMath.spanMin(ShiftMath.hm(d.startTime), ShiftMath.hm(d.endTime))
        let rest = max(0, d.rest)
        let w = sp - rest
        if sp <= 0 || w <= 0 { return nil }
        let hours = Double(w) / 60
        let mult = d.mult == 0 ? 1 : d.mult
        let tip = max(0, Double(d.tipText.replacingOccurrences(of: ",", with: ".")) ?? 0)
        let base = hours * j.rate
        let ot = base * (mult - 1)
        return (hours, base, ot, tip, base + ot + tip, j.rate, mult)
    }

    /// Save the settle / edit draft. Returns false when times or break are invalid.
    @discardableResult
    func commitDraft(_ d: ShiftDraft) -> Bool {
        guard let calc = draftCalc(d), let j = job(d.jobId) ?? jobs.first else { return false }
        let tip = calc.tip
        let start = ShiftMath.hm(d.startTime)
        let end = ShiftMath.hm(d.endTime)
        let note = d.note.trimmingCharacters(in: .whitespacesAndNewlines)
        let rest = max(0, d.rest)
        let mult = d.mult == 0 ? 1 : d.mult
        if d.mode == .edit, let id = d.shiftId, let idx = shifts.firstIndex(where: { $0.id == id }) {
            shifts[idx].jobId = j.id
            shifts[idx].date = ShiftMath.iso(d.date)
            shifts[idx].start = start
            shifts[idx].end = end
            shifts[idx].rest = rest
            shifts[idx].mult = mult
            shifts[idx].tip = tip
            shifts[idx].note = note
            saveShifts()
        } else {
            let rec = Shift(id: "s\(UUID().uuidString.prefix(10))", jobId: j.id, date: ShiftMath.iso(d.date),
                            start: start, end: end, rest: rest, mult: mult, tip: tip, note: note, demo: false)
            shifts.append(rec)
            saveShifts()
            clock = nil
            saveClock()
        }
        return true
    }

    func deleteShift(_ id: String) {
        shifts.removeAll { $0.id == id }
        saveShifts()
    }

    /// 补录一班（不动正在进行的计时状态）。
    @discardableResult
    func addQuickShift(jobId: String, date: Date, start: String, end: String, rest: Int,
                       mult: Double, tip: Double, note: String) -> Bool {
        guard let j = job(jobId) ?? jobs.first else { return false }
        let sp = ShiftMath.spanMin(start, end)
        let restClean = max(0, rest)
        if sp <= 0 || sp - restClean <= 0 { return false }
        let rec = Shift(id: "s\(UUID().uuidString.prefix(10))", jobId: j.id, date: ShiftMath.iso(date),
                        start: start, end: end, rest: restClean, mult: mult == 0 ? 1 : mult,
                        tip: max(0, tip), note: note, demo: false)
        shifts.append(rec)
        saveShifts()
        return true
    }

    func clearDemoShifts() {
        shifts = shifts.filter { !$0.demo }
        saveShifts()
    }

    func resetDemoShifts() {
        shifts = shifts.filter { !$0.demo } + makeDemoShifts()
        saveShifts()
    }

    // MARK: - Jobs

    @discardableResult
    func saveJob(id: String?, name: String, color: String, rate: Double, rest: Int, mult: Double) -> Bool {
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty, rate.isFinite, rate >= 0 else { return false }
        let rounded = (rate * 100).rounded() / 100
        if let id, let idx = jobs.firstIndex(where: { $0.id == id }) {
            jobs[idx].name = clean
            jobs[idx].color = color
            jobs[idx].rate = rounded
            jobs[idx].rest = rest
            jobs[idx].mult = mult
        } else {
            let j = Job(id: "j\(UUID().uuidString.prefix(8))", name: clean, color: color,
                        rate: rounded, rest: rest, mult: mult)
            jobs.append(j)
        }
        saveJobs()
        return true
    }

    @discardableResult
    func deleteJob(_ id: String) -> Bool {
        guard jobs.count > 1, let target = job(id) else { return false }
        shifts.removeAll { $0.jobId == target.id }
        jobs.removeAll { $0.id == target.id }
        if defaultJobID == target.id, let first = jobs.first {
            defaultJobID = first.id
            defaults.set(first.id, forKey: Keys.def)
        }
        if clock?.jobId == target.id {
            clock = nil
            saveClock()
        }
        saveJobs()
        saveShifts()
        return true
    }

    // MARK: - Preferences

    func setTax(_ value: Int) {
        let clamped = min(40, max(0, value))
        taxRate = clamped
        defaults.set(clamped, forKey: Keys.tax)
    }

    func setCurrency(_ value: String) {
        guard JobPalette.currencies.contains(value) else { return }
        currency = value
        defaults.set(value, forKey: Keys.cur)
    }
}
