import SwiftUI
import UIKit

/// 📊 发薪对账：周期切换、发薪小票大卡、按工作拆分、CSV 与工资明细卡导出。
struct PaycheckView: View {
    @EnvironmentObject private var data: ShiftStore
    @EnvironmentObject private var store: StoreManager
    @EnvironmentObject private var toast: ToastCenter

    @State private var mode: PeriodMode = .week
    @State private var off: Int = 0

    @State private var paywallReason: ProReason? = nil
    @State private var shareItems: ShareItems? = nil
    @State private var payCardPayload: PayCardPayload? = nil

    private var range: PeriodRange {
        ShiftMath.periodRange(mode: mode, off: off, today: data.now)
    }

    private var result: (list: [Shift], summary: PaySummary) {
        data.summarize(range: range, tax: data.taxRate)
    }

    private var summary: PaySummary { result.summary }

    private var currency: String { data.currency }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                payTop
                payslipCard
                byJobCard
                exportCard
            }
            .padding(.horizontal, 14)
            .padding(.top, 12)
            .padding(.bottom, 28)
        }
        .sheet(item: $paywallReason) { reason in
            ProPaywallView(reason: reason)
                .appAppearance()
        }
        .sheet(item: $shareItems) { payload in
            ActivityShareSheet(items: payload.items)
                .appAppearance()
        }
        .sheet(item: $payCardPayload) { payload in
            PayCardSheet(image: payload.image, periodText: ShiftFormat.periodLabel(range, mode: mode))
                .appAppearance()
        }
    }

    // MARK: - 周期切换

    private var payTop: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 3) {
                ForEach(PeriodMode.allCases) { item in
                    let on = mode == item
                    Button {
                        Haptics.select()
                        mode = item
                        off = 0
                    } label: {
                        Text(L10n.t(item.titleKey))
                            .font(.system(size: 13.5, weight: .bold))
                            .foregroundStyle(on ? Theme.onAccent : Theme.ink2)
                            .frame(maxWidth: .infinity)
                            .frame(height: 38)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(on ? AnyShapeStyle(Theme.accentGradient) : AnyShapeStyle(Color.clear))
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(4)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.fill))

            HStack(spacing: 10) {
                navButton(symbol: "chevron.left", enabled: off > -104) {
                    off = max(-104, off - 1)
                }
                VStack(spacing: 1) {
                    Text(ShiftFormat.periodLabel(range, mode: mode))
                        .font(.system(size: 15.5, weight: .heavy))
                        .foregroundStyle(Theme.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    Text(ShiftFormat.periodSub(mode: mode, off: off))
                        .font(.system(size: 11.5))
                        .foregroundStyle(Theme.muted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                .frame(maxWidth: .infinity)
                navButton(symbol: "chevron.right", enabled: off < 0) {
                    off = min(0, off + 1)
                }
            }

            if off < 0 {
                Button {
                    Haptics.tap()
                    off = 0
                } label: {
                    Text(L10n.t("Back to current period"))
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Theme.accentDeep)
                        .frame(maxWidth: .infinity)
                        .frame(height: 38)
                        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.accentSoft))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func navButton(symbol: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.tap()
            action()
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(Theme.ink)
                .frame(width: 40, height: 40)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.card))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Theme.line2, lineWidth: 1))
                .opacity(enabled ? 1 : 0.3)
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }

    // MARK: - 发薪小票大卡

    private var netFraction: Double {
        let a = summary
        return a.gross > 0 ? max(0, min(1, a.net / a.gross)) : 1
    }

    private var payslipCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            payslipTop
            payslipBar
            payslipLegend
            payslipHours
            Hairline()
            payslipRows
            taxPanel
            if summary.count == 0 {
                Text(L10n.t("No shifts in this period yet."))
                    .font(.system(size: 12.5))
                    .foregroundStyle(Theme.muted)
            }
            Hairline()
            payslipFoot
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: Theme.corner, style: .continuous).fill(Theme.card))
        .overlay(RoundedRectangle(cornerRadius: Theme.corner, style: .continuous).stroke(Theme.line2, lineWidth: 1))
        .shadow(color: Color.black.opacity(0.07), radius: 16, y: 9)
    }

    private var payslipTop: some View {
        HStack(alignment: .top, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(L10n.t("Est. take-home pay"))
                    .font(.system(size: 12.5, weight: .heavy))
                    .foregroundStyle(Theme.accentDeep)
                    .tracking(0.5)
                Text(ShiftFormat.money(summary.net, currency: currency))
                    .font(Theme.mono(42, weight: .heavy))
                    .foregroundStyle(Theme.accentDeep)
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
            }
            Spacer(minLength: 4)
            VStack(alignment: .trailing, spacing: 2) {
                Text(L10n.t("Gross"))
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(Theme.muted)
                Text(ShiftFormat.money(summary.gross, currency: currency))
                    .font(Theme.mono(17, weight: .bold))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.card2))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Theme.line2, lineWidth: 1))
        }
    }

    private var payslipBar: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(Theme.danger.opacity(0.55))
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(Theme.accentGradient)
                    .frame(width: geo.size.width * netFraction)
            }
        }
        .frame(height: 10)
    }

    private var payslipLegend: some View {
        let netPct = Int((netFraction * 100).rounded())
        return HStack(spacing: 12) {
            HStack(spacing: 5) {
                Circle().fill(Theme.accent).frame(width: 7, height: 7)
                Text(L10n.t("Take-home")).font(.system(size: 11.5)).foregroundStyle(Theme.muted)
                Text("\(netPct)%").font(.system(size: 11.5, weight: .bold)).foregroundStyle(Theme.ink2)
            }
            HStack(spacing: 5) {
                Circle().fill(Theme.danger.opacity(0.7)).frame(width: 7, height: 7)
                Text(L10n.t("Est. tax")).font(.system(size: 11.5)).foregroundStyle(Theme.muted)
                Text("\(100 - netPct)%").font(.system(size: 11.5, weight: .bold)).foregroundStyle(Theme.ink2)
            }
            Spacer(minLength: 2)
            Text(L10n.f("%d shifts · %d days", summary.count, summary.dayCount))
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(Theme.muted)
                .lineLimit(1)
        }
    }

    private var payslipHours: some View {
        HStack(spacing: 8) {
            hourCell(L10n.t("Total hours"), String(format: "%.2f h", summary.hours))
            hourCell(L10n.t("Regular"), String(format: "%.2f h", summary.normalH))
            hourCell(L10n.t("OT / premium"), String(format: "%.2f h", summary.otH))
        }
    }

    private func hourCell(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Theme.muted)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(value)
                .font(Theme.mono(15, weight: .bold))
                .foregroundStyle(Theme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 9)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.card2))
    }

    private var payslipRows: some View {
        VStack(spacing: 8) {
            rowLine(L10n.t("Base pay"), ShiftFormat.money(summary.base, currency: currency), strong: false)
            rowLine(L10n.t("Overtime premium"), ShiftFormat.money(summary.ot, currency: currency), strong: false)
            rowLine(L10n.t("Tips / allowance"), ShiftFormat.money(summary.tip, currency: currency), strong: false)
            Hairline()
            rowLine(L10n.t("Gross pay"), ShiftFormat.money(summary.gross, currency: currency), strong: true)
        }
    }

    private func rowLine(_ title: String, _ value: String, strong: Bool) -> some View {
        HStack {
            Text(title)
                .font(.system(size: strong ? 14.5 : 13.5, weight: strong ? .bold : .medium))
                .foregroundStyle(strong ? Theme.ink : Theme.ink2)
            Spacer()
            Text(value)
                .font(Theme.mono(strong ? 15 : 14, weight: strong ? .heavy : .semibold))
                .foregroundStyle(Theme.ink)
        }
    }

    private var taxBinding: Binding<Double> {
        Binding(get: { Double(data.taxRate) }, set: { data.setTax(Int($0.rounded())) })
    }

    private var taxTextBinding: Binding<Int> {
        Binding(get: { data.taxRate }, set: { data.setTax($0) })
    }

    private var taxPanel: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(L10n.t("Est. tax rate"))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.ink2)
                Spacer()
                HStack(spacing: 2) {
                    TextField("", value: taxTextBinding, format: .number)
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.trailing)
                        .font(Theme.mono(15, weight: .heavy))
                        .foregroundStyle(Theme.accentDeep)
                        .frame(width: 46)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 4)
                        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Theme.fill))
                    Text("%")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Theme.muted)
                }
            }
            Slider(value: taxBinding, in: 0...40, step: 1)
                .tint(Theme.accent)
            HStack {
                Text(L10n.t("Est. tax"))
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.muted)
                Text("-" + ShiftFormat.money(summary.tax, currency: currency))
                    .font(Theme.mono(12.5, weight: .bold))
                    .foregroundStyle(Theme.danger)
                Spacer()
                Text(L10n.t("0–40% adjustable"))
                    .font(.system(size: 11.5))
                    .foregroundStyle(Theme.faint)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.card2))
    }

    private var payslipFoot: some View {
        let avg = summary.hours > 0 ? summary.gross / summary.hours : 0
        let share = Int((netFraction * 100).rounded())
        return HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(L10n.t("Avg hourly (on total hours)"))
                    .font(.system(size: 11.5))
                    .foregroundStyle(Theme.muted)
                Text(ShiftFormat.money(avg, currency: currency))
                    .font(Theme.mono(15, weight: .bold))
                    .foregroundStyle(Theme.ink)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(L10n.t("Take-home share"))
                    .font(.system(size: 11.5))
                    .foregroundStyle(Theme.muted)
                Text("\(share)%")
                    .font(Theme.mono(15, weight: .bold))
                    .foregroundStyle(Theme.ink)
            }
        }
    }

    // MARK: - 按工作拆分（Pro）

    private var byJobCard: some View {
        SectionCard(title: L10n.t("By job")) {
            if !store.isPro {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(Theme.accent)
                        Text(L10n.t("By-job split is part of ShiftPay Pro."))
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Theme.ink2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    ActionButton(title: L10n.t("Unlock Pro"), icon: "crown.fill", kind: .primary, height: 42, fontSize: 14) {
                        paywallReason = .multiJobSplit
                    }
                }
            } else if summary.byJob.isEmpty {
                Text(L10n.t("No data yet"))
                    .font(.system(size: 12.5))
                    .foregroundStyle(Theme.muted)
            } else {
                VStack(spacing: 8) {
                    ForEach(summary.byJob) { bj in
                        HStack(spacing: 8) {
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .fill(Color(hex: bj.job.color))
                                .frame(width: 10, height: 10)
                            Text(bj.job.name)
                                .font(.system(size: 13.5, weight: .semibold))
                                .foregroundStyle(Theme.ink)
                                .lineLimit(1)
                            Spacer(minLength: 4)
                            Text(String(format: "%.2f h", bj.hours))
                                .font(Theme.mono(12.5, weight: .medium))
                                .foregroundStyle(Theme.muted)
                            Text(ShiftFormat.money(bj.gross, currency: currency))
                                .font(Theme.mono(13.5, weight: .bold))
                                .foregroundStyle(Theme.ink)
                                .frame(minWidth: 68, alignment: .trailing)
                        }
                    }
                }
            }
        }
    }

    // MARK: - 导出

    private var exportCard: some View {
        SectionCard(title: L10n.t("Export")) {
            VStack(alignment: .leading, spacing: 8) {
                ActionButton(title: L10n.t("Export CSV statement"), icon: "arrow.down.doc", kind: .primary, height: 46, fontSize: 14.5) {
                    exportCSV()
                }
                NoteText(text: L10n.t("UTF-8 CSV with BOM — opens cleanly in Excel / Numbers, with every shift and a summary."))
                ActionButton(title: L10n.t("Make pay detail card"), icon: "photo", kind: .soft, height: 46, fontSize: 14.5) {
                    makePayCard()
                }
                NoteText(text: L10n.t("1080×1350 PNG pay stub for payday records or sharing."))
            }
        }
    }

    private func exportCSV() {
        guard store.isPro else {
            paywallReason = .csvExport
            return
        }
        let csv = CSVExporter.makeCSV(result, range: range, tax: data.taxRate, store: data)
        guard let dataBytes = csv.data(using: .utf8) else {
            toast.show(L10n.t("Export failed — please try again"))
            return
        }
        let name = "ShiftPay_\(range.sStr)_\(range.eStr).csv"
        guard let url = ExportStore.write(dataBytes, fileName: name) else {
            toast.show(L10n.t("Export failed — please try again"))
            return
        }
        Haptics.success()
        shareItems = ShareItems(items: [url])
        toast.show(L10n.t("CSV statement exported"))
    }

    private func makePayCard() {
        let image = SharePosterRenderer.renderPayCard(summary: summary, range: range, mode: mode,
                                                      tax: data.taxRate, currency: currency)
        Haptics.tap()
        payCardPayload = PayCardPayload(image: image)
    }
}

struct PayCardPayload: Identifiable {
    let id = UUID()
    let image: UIImage
}

/// 工资明细卡预览与分享（1080×1350 PNG）。
struct PayCardSheet: View {
    let image: UIImage
    let periodText: String

    @Environment(\.dismiss) private var dismiss
    @State private var shareItems: ShareItems? = nil

    var body: some View {
        VStack(spacing: 0) {
            SheetHeader(title: L10n.t("Pay detail card")) { dismiss() }
            ScrollView {
                VStack(spacing: 12) {
                    Text(L10n.t("1080×1350 PNG · save it or share it on payday"))
                        .font(.system(size: 12.5))
                        .foregroundStyle(Theme.muted)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Theme.line2, lineWidth: 1))
                        .shadow(color: Color.black.opacity(0.12), radius: 18, y: 8)
                    ActionButton(title: L10n.t("Share / save image"), icon: "square.and.arrow.up", kind: .primary, height: 50) {
                        Haptics.tap()
                        shareItems = ShareItems(items: [image])
                    }
                    ActionButton(title: L10n.t("Close"), kind: .outline, height: 46, fontSize: 14.5) {
                        dismiss()
                    }
                    NoteText(text: periodText)
                        .frame(maxWidth: .infinity, alignment: .center)
                }
                .padding(.horizontal, 16)
                .padding(.top, 4)
                .padding(.bottom, 24)
            }
        }
        .background(Theme.sheet.ignoresSafeArea())
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .sheet(item: $shareItems) { payload in
            ActivityShareSheet(items: payload.items)
                .appAppearance()
        }
    }
}
