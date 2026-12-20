import StoreKit
import SwiftUI
import UIKit

/// ⚙️ 设置页：Pro、外观与语言、货币、推荐与反馈、评分、关于——出厂六件套都在这里。
struct SettingsView: View {
    @EnvironmentObject private var store: StoreManager
    @EnvironmentObject private var appearance: AppearanceStore
    @EnvironmentObject private var data: ShiftStore
    @Environment(\.openURL) private var openURL
    @Environment(\.requestReview) private var requestReview

    @AppStorage("shiftpay.rating") private var rating: Int = 0

    @State private var showPaywall = false
    @State private var paywallReason: ProReason = .general
    @State private var safariTarget: SafariTarget?
    @State private var shareItems: ShareItems?

    private var isPro: Bool { store.isPro }

    private var version: String {
        let short = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(short) (\(build))"
    }

    private var ratingMessage: String {
        if rating >= 5 { return L10n.t("Five stars — thank you!") }
        if rating >= 4 { return L10n.t("Thanks for the encouragement!") }
        if rating > 0 { return L10n.t("Thanks — we will keep improving.") }
        return L10n.t("Tap a star to rate (saved on this device)")
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                NoteText(text: L10n.t("ShiftPay · clock in with one tap, auto-calculate overtime, tips and take-home pay, track multiple jobs and export payslips — all on your iPhone, fully offline."))
                proCard
                appearanceCard
                currencyCard
                contactCard
                rateCard
                aboutCard
            }
            .padding(.horizontal, 14)
            .padding(.top, 12)
            .padding(.bottom, 28)
        }
        .sheet(isPresented: $showPaywall) {
            ProPaywallView(reason: paywallReason)
                .appAppearance()
        }
        .sheet(item: $safariTarget) { target in
            SafariView(url: target.url)
                .ignoresSafeArea()
                .appAppearance()
        }
        .sheet(item: $shareItems) { payload in
            ActivityShareSheet(items: payload.items)
                .appAppearance()
        }
    }

    // MARK: - Pro + 语言

    private var proCard: some View {
        VStack(spacing: 0) {
            SettingsRow(icon: "crown.fill",
                        title: "ShiftPay Pro",
                        subtitle: isPro ? L10n.t("Pro unlocked") : L10n.t("Lifetime · pay once, keep forever"),
                        value: isPro ? nil : "\(store.displayPrice) →",
                        tint: Theme.proGold,
                        badge: isPro ? "PRO" : nil) {
                if !isPro {
                    paywallReason = .general
                    showPaywall = true
                }
            }
            Hairline()
            SettingsRow(icon: "globe",
                        title: L10n.t("Language"),
                        subtitle: L10n.t("Switch between Chinese and English instantly."),
                        value: appearance.isChinese ? "中文" : "English") {
                appearance.toggleLanguage()
                Haptics.select()
            }
        }
        .padding(.horizontal, 14)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Theme.card))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Theme.line2, lineWidth: 1))
    }

    // MARK: - 外观

    private var appearanceCard: some View {
        SectionCard(title: L10n.t("Appearance")) {
            AppearancePicker()
        }
    }

    // MARK: - 货币

    private var currencyCard: some View {
        SectionCard(title: L10n.t("Currency")) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 5), spacing: 8) {
                ForEach(JobPalette.currencies, id: \.self) { cur in
                    ChipButton(title: cur, selected: data.currency == cur) {
                        data.setCurrency(cur)
                    }
                }
            }
            NoteText(text: L10n.t("Display symbol only — no exchange-rate conversion."))
        }
    }

    // MARK: - 推荐与支持

    private var contactCard: some View {
        VStack(spacing: 0) {
            SettingsRow(icon: "square.and.arrow.up",
                        title: L10n.t("Recommend to a friend"),
                        subtitle: L10n.t("Share ShiftPay with someone — always voluntary.")) {
                Haptics.tap()
                shareItems = ShareItems(items: [Invite.message, SharePosterRenderer.renderSharePoster()])
            }
            Hairline()
            SettingsRow(icon: "envelope",
                        title: L10n.t("Feedback"),
                        subtitle: L10n.f("Write to %@", AppLinks.mail),
                        arrow: true) {
                if let url = AppLinks.mailto {
                    openURL(url)
                }
            }
            Hairline()
            SettingsRow(icon: "star.fill",
                        title: L10n.t("Rate us"),
                        subtitle: L10n.t("A five-star helps a lot."),
                        tint: Theme.gold) {
                Haptics.tap()
                requestReview()
            }
            Hairline()
            SettingsRow(icon: "star.bubble",
                        title: L10n.t("Rate on the App Store"),
                        subtitle: L10n.t("Open the App Store review page."),
                        arrow: true) {
                if let url = AppLinks.ratingURL {
                    openURL(url)
                }
            }
            Hairline()
            SettingsRow(icon: "at",
                        title: "𝕏 @Qgg1688",
                        subtitle: L10n.t("The maker, daily."),
                        arrow: true) {
                if let url = AppLinks.xURL {
                    openURL(url)
                }
            }
            Hairline()
            SettingsRow(icon: "hand.raised",
                        title: L10n.t("Privacy policy"),
                        arrow: true) {
                if let url = AppLinks.privacyURL {
                    safariTarget = SafariTarget(url: url)
                }
            }
            Hairline()
            SettingsRow(icon: "questionmark.circle",
                        title: L10n.t("Technical support"),
                        arrow: true) {
                if let url = AppLinks.supportURL {
                    safariTarget = SafariTarget(url: url)
                }
            }
        }
        .padding(.horizontal, 14)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Theme.card))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Theme.line2, lineWidth: 1))
    }

    // MARK: - 评分卡片

    private var rateCard: some View {
        SectionCard(title: L10n.t("Enjoying ShiftPay?"), trailing: L10n.t("Tap to rate")) {
            HStack(spacing: 6) {
                ForEach(1...5, id: \.self) { index in
                    Button {
                        Haptics.select()
                        rating = index
                    } label: {
                        Image(systemName: rating >= index ? "star.fill" : "star")
                            .font(.system(size: 27, weight: .semibold))
                            .foregroundStyle(rating >= index ? Theme.gold : Theme.faint.opacity(0.55))
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(L10n.f("%d star", index))
                }
            }
            Text(ratingMessage)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Theme.ink2)
                .frame(maxWidth: .infinity)
                .multilineTextAlignment(.center)
            ActionButton(title: L10n.t("Rate on the App Store"), icon: "star.fill", kind: .outline, height: 44, fontSize: 14) {
                if let url = AppLinks.ratingURL {
                    openURL(url)
                }
            }
            NoteText(text: L10n.t("The stars above stay on this device; the button opens the App Store rating page."))
        }
    }

    // MARK: - 关于

    private var aboutCard: some View {
        SectionCard(title: L10n.t("About")) {
            VStack(alignment: .leading, spacing: 9) {
                Text(L10n.t("ShiftPay keeps your shifts, jobs and settings only on this iPhone. No account, no server, no tracking."))
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)
                Text(L10n.t("Shift records, jobs, the running timer and lightweight settings are saved locally with UserDefaults. CSV and pay-card images are only created when you tap export."))
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)
                Hairline()
                HStack {
                    Text("ShiftPay")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(Theme.ink2)
                    Spacer()
                    Text(version)
                        .font(Theme.mono(12, weight: .medium))
                        .foregroundStyle(Theme.faint)
                }
            }
        }
    }
}
