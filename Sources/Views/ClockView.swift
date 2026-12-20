import SwiftUI

/// ⏱️ 打卡记班：今日在岗实时计时卡 + 补录一班 + 近期班次流水。
struct ClockView: View {
    @EnvironmentObject private var data: ShiftStore
    @EnvironmentObject private var toast: ToastCenter
    @EnvironmentObject private var appearance: AppearanceStore

    @State private var draft: ShiftDraft? = nil

    // 补录一班表单
    @State private var qJobId: String = ""
    @State private var qDate: Date = Date()
    @State private var qStart: Date = ShiftMath.time(on: Date(), minutes: 9 * 60)
    @State private var qEnd: Date = ShiftMath.time(on: Date(), minutes: 17 * 60 + 30)
    @State private var qRest: Int = 30
    @State private var qMult: Double = 1
    @State private var qTip: String = ""
    @State private var qNote: String = ""

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                clockCard
                quickCard
                logCard
            }
            .padding(.horizontal, 14)
            .padding(.top, 12)
            .padding(.bottom, 28)
        }
        .sheet(item: $draft) { item in
            ShiftSheetView(draft: item)
                .appAppearance()
        }
        .onAppear {
            if qJobId.isEmpty { syncQuickToJob(data.defaultJob) }
        }
        .onChange(of: data.defaultJobID) { _, _ in
            if !data.isRunning { syncQuickToJob(data.defaultJob) }
        }
    }

    // MARK: - 今日在岗

    private var activeJob: Job? {
        if let c = data.clock {
            return data.job(c.jobId) ?? data.defaultJob
        }
        return data.defaultJob
    }

    private var isRunning: Bool { data.clock != nil }

    private var isPaused: Bool { data.clock?.pausedAt != nil }

    private var clockCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            clockHead
            jobChips
            timerBlock
            clockActions
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: Theme.corner, style: .continuous).fill(Theme.card))
        .overlay(RoundedRectangle(cornerRadius: Theme.corner, style: .continuous).stroke(Theme.line2, lineWidth: 1))
        .shadow(color: Color.black.opacity(0.07), radius: 16, y: 9)
    }

    private var clockHead: some View {
        HStack(alignment: .top, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(L10n.t("Today on the clock"))
                    .font(.system(size: 13, weight: .heavy))
                    .foregroundStyle(Theme.accentDeep)
                    .tracking(0.6)
                Text(ShiftFormat.dayLong(Date()))
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.muted)
            }
            Spacer(minLength: 4)
            statusPill
        }
    }

    private var statusPill: some View {
        let text: String
        let dot: Color
        let fg: Color
        let bg: Color
        if !isRunning {
            text = L10n.t("Off the clock")
            dot = Theme.faint
            fg = Theme.muted
            bg = Theme.fill
        } else if isPaused {
            text = L10n.t("On break")
            dot = Theme.amberInk
            fg = Theme.amberInk
            bg = Theme.amberSoft
        } else {
            text = L10n.t("On the clock")
            dot = Theme.accent
            fg = Theme.accentDeep
            bg = Theme.accentSoft
        }
        return HStack(spacing: 6) {
            Circle().fill(dot).frame(width: 7, height: 7)
            Text(text)
                .font(.system(size: 12, weight: .bold))
        }
        .foregroundStyle(fg)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(Capsule().fill(bg))
    }

    private var jobChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(data.jobs) { j in
                    jobChip(j)
                }
            }
            .padding(.vertical, 1)
        }
    }

    private func jobChip(_ j: Job) -> some View {
        let activeId = activeJob?.id
        let on = j.id == activeId
        let disabled = isRunning && !on
        return Button {
            Haptics.select()
            data.selectDefaultJob(j.id)
        } label: {
            HStack(spacing: 6) {
                Circle().fill(Color(hex: j.color)).frame(width: 9, height: 9)
                Text(j.name)
                    .font(.system(size: 13, weight: .bold))
                    .lineLimit(1)
            }
            .padding(.horizontal, 12)
            .frame(minHeight: 36)
            .foregroundStyle(on ? Theme.ink : Theme.ink2)
            .background(Capsule().fill(on ? Theme.fill2 : Theme.fill))
            .overlay(Capsule().stroke(on ? Color(hex: j.color) : Color.clear, lineWidth: 1.6))
            .contentShape(Capsule())
            .opacity(disabled ? 0.45 : 1)
        }
        .buttonStyle(.plain)
        .disabled(disabled)
    }

    private var timerBlock: some View {
        let stats = data.clockStats(at: data.now)
        let job = activeJob
        let cj = stats?.job ?? job
        let timerText = isRunning ? ShiftMath.fmtClock(stats?.activeSec ?? 0) : "00:00:00"
        let earned = isRunning ? (stats?.earned ?? 0) : 0
        let currency = data.currency
        return VStack(alignment: .leading, spacing: 2) {
            Text(timerText)
                .font(Theme.mono(52, weight: .bold))
                .foregroundStyle(Theme.ink)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
            Text(L10n.t("Earned this shift"))
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(Theme.muted)
                .padding(.top, 4)
            Text(ShiftFormat.money(earned, currency: currency))
                .font(Theme.mono(38, weight: .heavy))
                .foregroundStyle(Theme.accentDeep)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
            Text(metaLine(cj))
                .font(.system(size: 12))
                .foregroundStyle(Theme.muted)
                .padding(.top, 4)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 4)
    }

    private func metaLine(_ job: Job?) -> String {
        guard let job else { return "" }
        let rate = ShiftFormat.money(job.rate, currency: data.currency)
        let mult = ShiftFormat.fmt1(job.mult == 0 ? 1 : job.mult)
        if isRunning {
            return L10n.f("Rate %@ × %@x · Break %d min", rate, mult, job.rest)
        }
        return L10n.f("Rate %@ · Default %@x · Break %d min", rate, mult, job.rest)
    }

    private var clockActions: some View {
        Group {
            if !isRunning {
                ActionButton(title: L10n.t("Clock in"), icon: "play.fill", kind: .primary, height: 54) {
                    data.clockIn()
                    toast.show(L10n.t("Clocked in · timer running"))
                }
            } else {
                HStack(spacing: 10) {
                    ActionButton(title: isPaused ? L10n.t("Resume") : L10n.t("Start break"),
                                 icon: isPaused ? "play.fill" : "pause.fill",
                                 kind: .amber, height: 52, fontSize: 14) {
                        data.togglePause()
                        toast.show(isPaused ? L10n.t("Back to work") : L10n.t("Break started · timer paused"))
                    }
                    ActionButton(title: L10n.t("Clock out"), icon: "stop.fill", kind: .dark, height: 52, fontSize: 14) {
                        openSettle()
                    }
                }
            }
        }
    }

    private func openSettle() {
        guard let d = data.settleDraft() else { return }
        draft = d
    }

    // MARK: - 补录一班

    private var quickJob: Job? {
        data.job(qJobId) ?? data.defaultJob
    }

    private func syncQuickToJob(_ job: Job?) {
        guard let job else { return }
        qJobId = job.id
        qRest = max(0, job.rest)
        qMult = job.mult == 0 ? 1 : job.mult
    }

    private var quickRestOptions: [Int] {
        var rests = JobPalette.rests
        if !rests.contains(qRest) { rests.append(qRest); rests.sort() }
        return rests
    }

    private struct QuickResult {
        let job: Job
        let hours: Double
        let base: Double
        let ot: Double
        let tip: Double
        let gross: Double
    }

    private var quickResult: QuickResult? {
        guard let job = quickJob else { return nil }
        let start = ShiftMath.hm(qStart)
        let end = ShiftMath.hm(qEnd)
        let sp = ShiftMath.spanMin(start, end)
        let rest = max(0, qRest)
        let w = sp - rest
        if sp <= 0 || w <= 0 { return nil }
        let hours = Double(w) / 60
        let mult = qMult == 0 ? 1 : qMult
        let tip = max(0, Double(qTip.replacingOccurrences(of: ",", with: ".")) ?? 0)
        let base = hours * job.rate
        let ot = base * (mult - 1)
        return QuickResult(job: job, hours: hours, base: base, ot: ot, tip: tip, gross: base + ot + tip)
    }

    private var quickCard: some View {
        SectionCard(title: L10n.t("Add a past shift"),
                    subtitle: L10n.t("Forgot to clock in? Log it here")) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top, spacing: 10) {
                    VStack(alignment: .leading, spacing: 5) {
                        FieldLabel(text: L10n.t("Date"))
                        DatePicker("", selection: $qDate, displayedComponents: .date)
                            .labelsHidden()
                    }
                    VStack(alignment: .leading, spacing: 5) {
                        FieldLabel(text: L10n.t("Job"))
                        JobPickerMenu(jobs: data.jobs, selection: $qJobId) { job in
                            qRest = max(0, job.rest)
                            qMult = job.mult == 0 ? 1 : job.mult
                        }
                    }
                    .frame(maxWidth: .infinity)
                }

                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 5) {
                        FieldLabel(text: L10n.t("Start"))
                        DatePicker("", selection: $qStart, displayedComponents: .hourAndMinute)
                            .labelsHidden()
                    }
                    VStack(alignment: .leading, spacing: 5) {
                        FieldLabel(text: L10n.t("End"))
                        DatePicker("", selection: $qEnd, displayedComponents: .hourAndMinute)
                            .labelsHidden()
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    FieldLabel(text: L10n.t("Unpaid break"))
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                        ForEach(quickRestOptions, id: \.self) { r in
                            ChipButton(title: L10n.f("%d min", r), selected: qRest == r) {
                                qRest = r
                            }
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    FieldLabel(text: L10n.t("Overtime rate"))
                    HStack(spacing: 8) {
                        ForEach(JobPalette.mults, id: \.self) { m in
                            ChipButton(title: ShiftFormat.multLabel(m), selected: qMult == m) {
                                qMult = m
                            }
                        }
                    }
                }

                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 5) {
                        FieldLabel(text: L10n.t("Tips / allowance"))
                        TipTextField(text: $qTip, currency: data.currency)
                    }
                    VStack(alignment: .leading, spacing: 5) {
                        FieldLabel(text: L10n.t("Note"))
                        TextField(L10n.t("Optional, e.g. night shift"), text: $qNote)
                            .font(.system(size: 15))
                            .padding(.horizontal, 12)
                            .frame(height: 42)
                            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.fill))
                    }
                }

                quickPreview
                ActionButton(title: L10n.t("Save shift"), icon: "checkmark", kind: .primary, height: 48) {
                    saveQuick()
                }
            }
        }
    }

    private var quickPreview: some View {
        let currency = data.currency
        return Group {
            if let c = quickResult {
                VStack(alignment: .leading, spacing: 3) {
                    Text(L10n.f("%@ h · Total %@", String(format: "%.2f", c.hours), ShiftFormat.money(c.gross, currency: currency)))
                        .font(.system(size: 14, weight: .heavy))
                        .foregroundStyle(Theme.ink)
                    Text(L10n.f("Base %@ · OT %@ · Tips %@",
                                ShiftFormat.money(c.base, currency: currency),
                                ShiftFormat.money(c.ot, currency: currency),
                                ShiftFormat.money(c.tip, currency: currency)))
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.muted)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.card2))
            } else {
                Text(L10n.t("End must be after start, and break must be shorter than the shift"))
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(Theme.danger)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.dangerSoft))
            }
        }
    }

    private func saveQuick() {
        guard let c = quickResult else {
            toast.show(L10n.t("Check start/end times and break"))
            return
        }
        let ok = data.addQuickShift(jobId: c.job.id, date: qDate, start: ShiftMath.hm(qStart), end: ShiftMath.hm(qEnd),
                                    rest: max(0, qRest), mult: qMult == 0 ? 1 : qMult, tip: c.tip,
                                    note: qNote.trimmingCharacters(in: .whitespacesAndNewlines))
        if ok {
            qTip = ""
            qNote = ""
            Haptics.success()
            toast.show(L10n.f("Shift added · %@", ShiftFormat.money(c.gross, currency: data.currency)))
        } else {
            toast.show(L10n.t("Check start/end times and break"))
        }
    }

    // MARK: - 近期班次流水

    private var sortedShifts: [Shift] {
        data.shifts.sorted { a, b in
            if a.date != b.date { return a.date > b.date }
            return ShiftMath.toMin(a.start) > ShiftMath.toMin(b.start)
        }
    }

    private var logCard: some View {
        SectionCard(title: L10n.t("Recent shifts"),
                    subtitle: L10n.f("%d shifts · tap to edit", data.shifts.count)) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 8) {
                    if data.demoCount > 0 {
                        Button {
                            Haptics.tap()
                            data.clearDemoShifts()
                            toast.show(L10n.t("Sample shifts cleared"))
                        } label: {
                            Text(L10n.t("Clear samples"))
                                .font(.system(size: 12.5, weight: .bold))
                                .foregroundStyle(Theme.ink2)
                                .padding(.horizontal, 10)
                                .frame(height: 32)
                                .background(Capsule().fill(Theme.fill))
                        }
                        .buttonStyle(.plain)
                    }
                    Button {
                        Haptics.tap()
                        data.resetDemoShifts()
                        toast.show(L10n.t("Sample shifts restored"))
                    } label: {
                        Text(L10n.t("Reset samples"))
                            .font(.system(size: 12.5, weight: .bold))
                            .foregroundStyle(Theme.ink2)
                            .padding(.horizontal, 10)
                            .frame(height: 32)
                            .background(Capsule().fill(Theme.fill))
                    }
                    .buttonStyle(.plain)
                    Spacer()
                }
                .padding(.bottom, 4)

                if sortedShifts.isEmpty {
                    VStack(spacing: 4) {
                        Text(L10n.t("No shifts yet."))
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(Theme.ink2)
                        Text(L10n.t("Tap “Clock in” above, or add a past shift."))
                            .font(.system(size: 12.5))
                            .foregroundStyle(Theme.muted)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 22)
                } else {
                    VStack(spacing: 0) {
                        ForEach(sortedShifts) { s in
                            ShiftRowView(shift: s) {
                                draft = data.editDraft(for: s)
                            }
                            if s.id != sortedShifts.last?.id {
                                Hairline()
                            }
                        }
                    }
                }
            }
        }
    }
}

// MARK: - 班次行

struct ShiftRowView: View {
    @EnvironmentObject private var data: ShiftStore
    let shift: Shift
    let onTap: () -> Void

    private var calc: ShiftCalc { data.shiftCalc(shift) }

    private var badges: some View {
        HStack(spacing: 5) {
            if calc.mult > 1.02 {
                Text(ShiftFormat.multShort(calc.mult))
                    .font(.system(size: 10.5, weight: .heavy))
                    .foregroundStyle(calc.mult >= 1.95 ? Theme.dangerDeep : Theme.amberInk)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(calc.mult >= 1.95 ? Theme.dangerSoft : Theme.amberSoft))
            }
            if shift.demo {
                Text(L10n.t("Sample"))
                    .font(.system(size: 10.5, weight: .heavy))
                    .foregroundStyle(Theme.muted)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(Theme.fill))
            }
        }
    }

    private var metaText: String {
        let day = ShiftMath.parseISO(shift.date)
        var text = "\(ShiftFormat.dateShort(day)) · \(shift.start)–\(shift.end) · " + String(format: "%.2f h", calc.hours)
        if calc.tip > 0 {
            text += " · " + L10n.f("Tips %@", ShiftFormat.money(calc.tip, currency: data.currency))
        }
        return text
    }

    var body: some View {
        Button {
            Haptics.tap()
            onTap()
        } label: {
            HStack(alignment: .center, spacing: 10) {
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(Color(hex: calc.job.color))
                    .frame(width: 9, height: 36)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(calc.job.name)
                            .font(.system(size: 14.5, weight: .bold))
                            .foregroundStyle(Theme.ink)
                            .lineLimit(1)
                        badges
                    }
                    Text(metaText)
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.muted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    if !shift.note.isEmpty {
                        Text(shift.note)
                            .font(.system(size: 12))
                            .foregroundStyle(Theme.faint)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 4)
                VStack(alignment: .trailing, spacing: 2) {
                    Text(ShiftFormat.money(calc.gross, currency: data.currency))
                        .font(Theme.mono(14.5, weight: .bold))
                        .foregroundStyle(Theme.ink)
                }
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Theme.faint)
            }
            .padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 小控件

/// 工作选择菜单（补录一班表单用）。
struct JobPickerMenu: View {
    let jobs: [Job]
    @Binding var selection: String
    var onChange: (Job) -> Void = { _ in }

    private var current: Job? {
        jobs.first { $0.id == selection } ?? jobs.first
    }

    var body: some View {
        Menu {
            ForEach(jobs) { j in
                Button {
                    selection = j.id
                    onChange(j)
                } label: {
                    Text(j.name)
                }
            }
        } label: {
            HStack(spacing: 6) {
                Text(current?.name ?? "—")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                Spacer(minLength: 2)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Theme.muted)
            }
            .padding(.horizontal, 12)
            .frame(height: 42)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.fill))
        }
    }
}

/// 小费输入框：左侧货币符号。
struct TipTextField: View {
    @Binding var text: String
    let currency: String

    var body: some View {
        HStack(spacing: 4) {
            Text(currency)
                .font(Theme.mono(15, weight: .semibold))
                .foregroundStyle(Theme.muted)
            TextField("0.00", text: $text)
                .font(Theme.mono(15))
                .keyboardType(.decimalPad)
        }
        .padding(.horizontal, 12)
        .frame(height: 42)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.fill))
    }
}
