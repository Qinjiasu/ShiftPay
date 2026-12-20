import SwiftUI

/// 为什么弹出付费墙：碰到新增工作、导出 CSV 或按工作拆分时给出对应说明。
enum ProReason: String, Identifiable {
    case general
    case unlimitedJobs
    case csvExport
    case multiJobSplit

    var id: String { rawValue }

    var message: String {
        switch self {
        case .general:
            return L10n.t("Unlock unlimited jobs, CSV statements and by-job split.")
        case .unlimitedJobs:
            return L10n.t("Free keeps 1 job; Pro unlocks unlimited part-time, side and full-time jobs.")
        case .csvExport:
            return L10n.t("Exporting a CSV statement is part of ShiftPay Pro.")
        case .multiJobSplit:
            return L10n.t("Seeing pay split by job is part of ShiftPay Pro.")
        }
    }
}

/// 碰到免费额度或 Pro 功能时弹出来的付费墙：$0.99 一次买断，无订阅。
struct ProPaywallView: View {
    let reason: ProReason

    @EnvironmentObject private var store: StoreManager
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            SheetHeader(title: L10n.t("ShiftPay Pro")) { dismiss() }

            ScrollView {
                VStack(spacing: 16) {
                    heroCard
                    featureCard
                    Text(reason.message)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Theme.accent)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 12)

                    if let error = store.errorMessage {
                        Text(error)
                            .font(.system(size: 12))
                            .foregroundStyle(Theme.danger)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 12)
                    }

                    VStack(spacing: 10) {
                        Button {
                            Task {
                                let success = await store.purchasePro()
                                if success {
                                    Haptics.success()
                                    dismiss()
                                }
                            }
                        } label: {
                            HStack(spacing: 8) {
                                if store.isPurchasing {
                                    ProgressView()
                                        .progressViewStyle(.circular)
                                        .tint(Theme.onGold)
                                } else {
                                    Image(systemName: "crown.fill")
                                        .font(.system(size: 14, weight: .bold))
                                    Text(store.isPro ? L10n.t("Pro unlocked") : L10n.f("Unlock Pro for %@", store.displayPrice))
                                        .font(.system(size: 16, weight: .heavy))
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .foregroundStyle(Theme.onGold)
                            .background(RoundedRectangle(cornerRadius: 15, style: .continuous).fill(Theme.goldGradient))
                            .shadow(color: Theme.proGold.opacity(0.35), radius: 14, y: 6)
                        }
                        .buttonStyle(.plain)
                        .disabled(store.isPurchasing || store.isPro)

                        HStack(spacing: 22) {
                            Button(L10n.t("Restore purchase")) {
                                Task {
                                    await store.restorePurchases()
                                    if store.isPro {
                                        Haptics.success()
                                        dismiss()
                                    }
                                }
                            }
                            Button(L10n.t("Maybe later")) { dismiss() }
                        }
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Theme.ink2)
                        .buttonStyle(.plain)
                    }
                    .padding(.top, 4)

                    Text(L10n.t("One-time purchase, no subscription, family sharing supported. Billed through the App Store."))
                        .font(.system(size: 11.5))
                        .foregroundStyle(Theme.faint)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 18)
                        .padding(.bottom, 12)
                }
                .padding(.horizontal, 16)
                .padding(.top, 4)
            }
        }
        .background(Theme.sheet.ignoresSafeArea())
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .onAppear { store.clearError() }
    }

    private var heroCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("SHIFTPAY PRO")
                .font(Theme.mono(10.5, weight: .semibold))
                .tracking(2)
                .foregroundStyle(Theme.proGold.opacity(0.9))

            VStack(alignment: .leading, spacing: 4) {
                Text(store.isPro ? L10n.t("Pro unlocked") : L10n.f("%@ · lifetime", store.displayPrice))
                    .font(Theme.display(26, weight: .bold))
                    .foregroundStyle(Theme.proText)
                Text(L10n.t("Lifetime · pay once, keep forever"))
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.proText.opacity(0.75))
            }

            VStack(alignment: .leading, spacing: 7) {
                proLine(L10n.t("Unlimited jobs: full-time, part-time, side gigs"))
                proLine(L10n.t("Per-job hourly rate, break & overtime defaults"))
                proLine(L10n.t("Export UTF-8 BOM CSV paycheck statements"))
                proLine(L10n.t("By-job split on the payslip"))
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Theme.proGradient)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Theme.proGold.opacity(0.35), lineWidth: 1)
        )
    }

    private func proLine(_ text: String) -> some View {
        HStack(spacing: 7) {
            Image(systemName: "checkmark")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(Theme.proGold)
            Text(text)
                .font(.system(size: 13.5))
                .foregroundStyle(Theme.proText.opacity(0.92))
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var featureCard: some View {
        VStack(alignment: .leading, spacing: 13) {
            featureRow(icon: "briefcase.fill",
                       title: L10n.t("Unlimited jobs"),
                       detail: L10n.t("Free keeps 1 job. Pro unlocks as many part-time, side and full-time jobs as you like."))
            featureRow(icon: "slider.horizontal.3",
                       title: L10n.t("Per-job rules"),
                       detail: L10n.t("Each job has its own rate, color, unpaid break and overtime multiplier."))
            featureRow(icon: "tablecells",
                       title: L10n.t("CSV statement"),
                       detail: L10n.t("Export every shift and a summary as UTF-8 CSV with BOM — opens cleanly in Excel and Numbers."))
            featureRow(icon: "chart.bar.fill",
                       title: L10n.t("By-job split"),
                       detail: L10n.t("See hours and gross for each job on the payslip card."))
            featureRow(icon: "infinity",
                       title: L10n.t("Free core stays free"),
                       detail: L10n.t("Clock in, add past shifts, weekly / biweekly / monthly pay stats and the pay detail card are always free."))
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Theme.card))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Theme.line2, lineWidth: 1))
    }

    private func featureRow(icon: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Theme.accent)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 14.5, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                Text(detail)
                    .font(.system(size: 12.5))
                    .foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
