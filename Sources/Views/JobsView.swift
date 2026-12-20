import SwiftUI

struct JobDraft: Identifiable {
    let id = UUID()
    var jobId: String?
    var name: String
    var color: String
    var rateText: String
    var rest: Int
    var mult: Double
}

/// 💼 多份工作：免费版 1 份，Pro 解锁无限份兼职 / 副业。
struct JobsView: View {
    @EnvironmentObject private var data: ShiftStore
    @EnvironmentObject private var store: StoreManager
    @EnvironmentObject private var toast: ToastCenter

    @State private var jobDraft: JobDraft? = nil
    @State private var paywallReason: ProReason? = nil

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                pageHead
                ForEach(data.jobs) { j in
                    jobCard(j)
                }
                addJobCard
                footNote
            }
            .padding(.horizontal, 14)
            .padding(.top, 12)
            .padding(.bottom, 28)
        }
        .sheet(item: $jobDraft) { draft in
            JobSheetView(draft: draft)
                .appAppearance()
        }
        .sheet(item: $paywallReason) { reason in
            ProPaywallView(reason: reason)
                .appAppearance()
        }
    }

    private var pageHead: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(L10n.t("Jobs"))
                .font(Theme.display(26, weight: .bold))
                .foregroundStyle(Theme.ink)
            Text(L10n.t("Track full-time, part-time and side gigs separately — each with its own rate and defaults."))
                .font(.system(size: 12.5))
                .foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func jobCard(_ j: Job) -> some View {
        let isDef = j.id == data.defaultJobID
        let rate = ShiftFormat.money(j.rate, currency: data.currency)
        let initial = String(j.name.trimmingCharacters(in: .whitespaces).prefix(1)).uppercased()
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Text(initial.isEmpty ? "?" : initial)
                    .font(.system(size: 16, weight: .heavy))
                    .foregroundStyle(Color.white)
                    .frame(width: 36, height: 36)
                    .background(RoundedRectangle(cornerRadius: 11, style: .continuous).fill(Color(hex: j.color)))
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(j.name)
                            .font(.system(size: 16, weight: .heavy))
                            .foregroundStyle(Theme.ink)
                            .lineLimit(1)
                        if isDef {
                            Text(L10n.t("Default"))
                                .font(.system(size: 10, weight: .heavy))
                                .foregroundStyle(Theme.accentDeep)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(Theme.accentSoft))
                        }
                    }
                }
                Spacer(minLength: 4)
                VStack(alignment: .trailing, spacing: 0) {
                    Text(rate)
                        .font(Theme.mono(18, weight: .heavy))
                        .foregroundStyle(Theme.ink)
                    Text("/ " + L10n.t("hour"))
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.muted)
                }
            }
            HStack(spacing: 6) {
                Text(L10n.f("Break %d min", max(0, j.rest)))
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.muted)
                Text("·").foregroundStyle(Theme.faint)
                Text(L10n.f("Default %@x", ShiftFormat.fmt1(j.mult == 0 ? 1 : j.mult)))
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.muted)
            }
            HStack(spacing: 8) {
                if isDef {
                    Text("✓ " + L10n.t("Current default"))
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Theme.accentDeep)
                } else {
                    smallButton(L10n.t("Set default"), filled: false) {
                        Haptics.select()
                        data.selectDefaultJob(j.id)
                        toast.show(L10n.t("Default job changed"))
                    }
                }
                Spacer()
                smallButton(L10n.t("Edit"), filled: true) {
                    openEdit(j)
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Theme.card))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(isDef ? Color(hex: j.color).opacity(0.65) : Color.clear, lineWidth: 1.6)
        )
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Theme.line2, lineWidth: 1))
        .shadow(color: Color.black.opacity(0.06), radius: 14, y: 8)
    }

    private func smallButton(_ title: String, filled: Bool, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.tap()
            action()
        } label: {
            Text(title)
                .font(.system(size: 12.5, weight: .bold))
                .foregroundStyle(filled ? Theme.accentDeep : Theme.ink2)
                .padding(.horizontal, 11)
                .frame(height: 32)
                .background(Capsule().fill(filled ? Theme.accentSoft : Theme.fill))
        }
        .buttonStyle(.plain)
    }

    private var addJobCard: some View {
        Button {
            Haptics.tap()
            if !store.isPro {
                paywallReason = .unlimitedJobs
                return
            }
            openNew()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "plus")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Theme.accentDeep)
                    .frame(width: 36, height: 36)
                    .background(Circle().fill(Theme.accentSoft))
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.t("Add job"))
                        .font(.system(size: 15, weight: .heavy))
                        .foregroundStyle(Theme.ink)
                    Text(store.isPro ? L10n.t("Pro unlocked · unlimited") : L10n.t("Pro · unlimited"))
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.muted)
                }
                Spacer()
                if !store.isPro {
                    ProBadge()
                }
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Theme.faint)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Theme.card.opacity(0.6)))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(Theme.accent.opacity(0.45), style: StrokeStyle(lineWidth: 1.5, dash: [6, 5]))
            )
        }
        .buttonStyle(.plain)
    }

    private var footNote: some View {
        Text(store.isPro
             ? L10n.t("Pro unlocked: add as many jobs as you like.")
             : L10n.t("Free version supports 1 job; Pro ($0.99 one-time) unlocks unlimited jobs."))
            .font(.system(size: 12))
            .foregroundStyle(Theme.muted)
            .frame(maxWidth: .infinity, alignment: .center)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, 4)
    }

    private func openNew() {
        let color = JobPalette.colors[data.jobs.count % JobPalette.colors.count]
        jobDraft = JobDraft(jobId: nil, name: "", color: color, rateText: "", rest: 30, mult: 1)
    }

    private func openEdit(_ j: Job) {
        jobDraft = JobDraft(jobId: j.id, name: j.name, color: j.color,
                            rateText: ShiftFormat.fmtN(j.rate).replacingOccurrences(of: ".00", with: ""),
                            rest: max(0, j.rest), mult: j.mult == 0 ? 1 : j.mult)
    }
}
