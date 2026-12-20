import SwiftUI

/// 新增 / 编辑工作的弹出表单。
struct JobSheetView: View {
    @EnvironmentObject private var data: ShiftStore
    @EnvironmentObject private var toast: ToastCenter
    @Environment(\.dismiss) private var dismiss

    @State private var draft: JobDraft
    @State private var delArmed: Bool = false

    init(draft: JobDraft) {
        _draft = State(initialValue: draft)
    }

    private var isEdit: Bool { draft.jobId != nil }

    private var restOptions: [Int] {
        var rests = JobPalette.rests
        if !rests.contains(draft.rest) {
            rests.append(draft.rest)
            rests.sort()
        }
        return rests
    }

    private var shiftCountForJob: Int {
        guard let id = draft.jobId else { return 0 }
        return data.shifts.filter { $0.jobId == id }.count
    }

    var body: some View {
        VStack(spacing: 0) {
            SheetHeader(title: isEdit ? L10n.t("Edit job") : L10n.t("Add job")) { dismiss() }
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 5) {
                        FieldLabel(text: L10n.t("Job name"))
                        TextField(L10n.t("e.g. Morning Brew"), text: $draft.name)
                            .font(.system(size: 16, weight: .semibold))
                            .padding(.horizontal, 12)
                            .frame(height: 46)
                            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.fill))
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        FieldLabel(text: L10n.t("Color"))
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 8), spacing: 10) {
                            ForEach(JobPalette.colors, id: \.self) { hex in
                                swatch(hex)
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 5) {
                        FieldLabel(text: L10n.t("Default hourly rate"))
                        TipTextField(text: $draft.rateText, currency: data.currency)
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        FieldLabel(text: L10n.t("Default unpaid break"))
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                            ForEach(restOptions, id: \.self) { r in
                                ChipButton(title: L10n.f("%d min", r), selected: draft.rest == r) {
                                    draft.rest = r
                                }
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        FieldLabel(text: L10n.t("Default overtime rate"))
                        HStack(spacing: 8) {
                            ForEach(JobPalette.mults, id: \.self) { m in
                                ChipButton(title: ShiftFormat.multLabel(m), selected: draft.mult == m) {
                                    draft.mult = m
                                }
                            }
                        }
                    }

                    ActionButton(title: L10n.t("Save"), icon: "checkmark", kind: .primary, height: 50) {
                        save()
                    }

                    HStack(spacing: 10) {
                        ActionButton(title: L10n.t("Cancel"), kind: .outline, height: 46, fontSize: 14) {
                            dismiss()
                        }
                        if isEdit && data.jobs.count > 1 {
                            ActionButton(title: deleteTitle, kind: .danger, height: 46, fontSize: 13.5) {
                                delete()
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 4)
                .padding(.bottom, 24)
            }
        }
        .background(Theme.sheet.ignoresSafeArea())
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }

    private func swatch(_ hex: String) -> some View {
        let on = draft.color == hex
        return Button {
            Haptics.select()
            draft.color = hex
        } label: {
            Circle()
                .fill(Color(hex: hex))
                .frame(width: 32, height: 32)
                .overlay(
                    Circle()
                        .stroke(on ? Theme.ink : Color.clear, lineWidth: 2.5)
                        .padding(-4)
                )
                .frame(maxWidth: .infinity, minHeight: 40)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(hex)
    }

    private var deleteTitle: String {
        if delArmed {
            let count = shiftCountForJob
            return count > 0 ? L10n.f("Tap again: also deletes %d shifts", count) : L10n.t("Tap again to delete")
        }
        return L10n.t("Delete job")
    }

    private func save() {
        let raw = draft.rateText.replacingOccurrences(of: ",", with: ".")
        guard !draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            toast.show(L10n.t("Enter a job name"))
            return
        }
        guard let rate = Double(raw), rate.isFinite, rate >= 0 else {
            toast.show(L10n.t("Enter a valid hourly rate"))
            return
        }
        let ok = data.saveJob(id: draft.jobId, name: draft.name, color: draft.color, rate: rate,
                              rest: max(0, draft.rest), mult: draft.mult == 0 ? 1 : draft.mult)
        if ok {
            Haptics.success()
            toast.show(L10n.t("Job saved"))
            dismiss()
        } else {
            toast.show(L10n.t("Enter a valid hourly rate"))
        }
    }

    private func delete() {
        guard let id = draft.jobId else { return }
        if !delArmed {
            delArmed = true
            Haptics.warning()
            return
        }
        if data.deleteJob(id) {
            Haptics.success()
            toast.show(L10n.t("Job deleted"))
            dismiss()
        }
    }
}
