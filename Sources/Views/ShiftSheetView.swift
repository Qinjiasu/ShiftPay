import SwiftUI

/// 下班结算 / 编辑班次 的弹出表单（对应 Mini-App 的 shift sheet）。
struct ShiftSheetView: View {
    @EnvironmentObject private var data: ShiftStore
    @EnvironmentObject private var toast: ToastCenter
    @Environment(\.dismiss) private var dismiss

    @State private var draft: ShiftDraft
    @State private var delArmed: Bool = false

    init(draft: ShiftDraft) {
        _draft = State(initialValue: draft)
    }

    private var isEdit: Bool { draft.mode == .edit }

    private var currentJob: Job? {
        data.job(draft.jobId) ?? data.defaultJob
    }

    private var restOptions: [Int] {
        var rests = JobPalette.rests
        if !rests.contains(draft.rest) {
            rests.append(draft.rest)
            rests.sort()
        }
        return rests
    }

    var body: some View {
        VStack(spacing: 0) {
            SheetHeader(title: isEdit ? L10n.t("Edit shift") : L10n.t("Clock out")) { dismiss() }
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if !isEdit {
                        Text(L10n.t("Check this shift and save — it will be added to your log."))
                            .font(.system(size: 12.5))
                            .foregroundStyle(Theme.muted)
                        jobChip
                    } else {
                        VStack(alignment: .leading, spacing: 5) {
                            FieldLabel(text: L10n.t("Job"))
                            JobPickerMenu(jobs: data.jobs, selection: $draft.jobId)
                        }
                    }

                    VStack(alignment: .leading, spacing: 5) {
                        FieldLabel(text: L10n.t("Date"))
                        DatePicker("", selection: $draft.date, displayedComponents: .date)
                            .labelsHidden()
                    }

                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 5) {
                            FieldLabel(text: L10n.t("Start"))
                            DatePicker("", selection: $draft.startTime, displayedComponents: .hourAndMinute)
                                .labelsHidden()
                        }
                        VStack(alignment: .leading, spacing: 5) {
                            FieldLabel(text: L10n.t("End"))
                            DatePicker("", selection: $draft.endTime, displayedComponents: .hourAndMinute)
                                .labelsHidden()
                        }
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        FieldLabel(text: L10n.t("Unpaid break"))
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                            ForEach(restOptions, id: \.self) { r in
                                ChipButton(title: L10n.f("%d min", r), selected: draft.rest == r) {
                                    draft.rest = r
                                }
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        FieldLabel(text: L10n.t("Overtime rate"))
                        HStack(spacing: 8) {
                            ForEach(JobPalette.mults, id: \.self) { m in
                                ChipButton(title: ShiftFormat.multLabel(m), selected: draft.mult == m) {
                                    draft.mult = m
                                }
                            }
                        }
                    }

                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 5) {
                            FieldLabel(text: L10n.t("Tips / allowance"))
                            TipTextField(text: $draft.tipText, currency: data.currency)
                        }
                        VStack(alignment: .leading, spacing: 5) {
                            FieldLabel(text: L10n.t("Note"))
                            TextField(L10n.t("Optional"), text: $draft.note)
                                .font(.system(size: 15))
                                .padding(.horizontal, 12)
                                .frame(height: 42)
                                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.fill))
                        }
                    }

                    preview

                    ActionButton(title: isEdit ? L10n.t("Save changes") : L10n.t("Save & clock out"),
                                 icon: "checkmark", kind: .primary, height: 50) {
                        save()
                    }

                    if isEdit {
                        HStack(spacing: 10) {
                            ActionButton(title: L10n.t("Cancel"), kind: .outline, height: 46, fontSize: 14) {
                                dismiss()
                            }
                            ActionButton(title: delArmed ? L10n.t("Tap again to delete") : L10n.t("Delete shift"),
                                         kind: .danger, height: 46, fontSize: 14) {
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

    private var jobChip: some View {
        let job = currentJob
        return HStack(spacing: 6) {
            Circle().fill(Color(hex: job?.color ?? "889999")).frame(width: 9, height: 9)
            Text(job?.name ?? "—")
                .font(.system(size: 13.5, weight: .bold))
                .foregroundStyle(Theme.ink)
        }
        .padding(.horizontal, 12)
        .frame(minHeight: 36)
        .background(Capsule().fill(Theme.fill))
        .overlay(Capsule().stroke(Color(hex: job?.color ?? "889999"), lineWidth: 1.6))
    }

    private var preview: some View {
        let currency = data.currency
        return Group {
            if let c = data.draftCalc(draft) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(previewMain(calc: c, currency: currency))
                        .font(.system(size: 14, weight: .heavy))
                        .foregroundStyle(Theme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(L10n.f("Base %@ · OT premium %@",
                                ShiftFormat.money(c.base, currency: currency),
                                ShiftFormat.money(c.ot, currency: currency)))
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.muted)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.card))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Theme.line2, lineWidth: 1))
            } else {
                Text(L10n.t("Check start/end times and break"))
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(Theme.danger)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.dangerSoft))
            }
        }
    }

    private func previewMain(calc c: (hours: Double, base: Double, ot: Double, tip: Double, gross: Double, rate: Double, mult: Double),
                             currency: String) -> String {
        var line = L10n.f("%.2f h × %@ × %@x", c.hours, ShiftFormat.money(c.rate, currency: currency), ShiftFormat.fmt1(c.mult))
        if c.tip > 0 {
            line += " + " + L10n.f("Tips %@", ShiftFormat.money(c.tip, currency: currency))
        }
        return line + " = " + ShiftFormat.money(c.gross, currency: currency)
    }

    private func save() {
        if data.commitDraft(draft) {
            Haptics.success()
            if isEdit {
                toast.show(L10n.t("Changes saved"))
            } else if let c = draftCalcForToast() {
                toast.show(L10n.f("Clocked out · shift saved %@", ShiftFormat.money(c.gross, currency: data.currency)))
            } else {
                toast.show(L10n.t("Clocked out · shift saved"))
            }
            dismiss()
        } else {
            Haptics.warning()
            toast.show(L10n.t("Check the times and break"))
        }
    }

    private func draftCalcForToast() -> (hours: Double, base: Double, ot: Double, tip: Double, gross: Double, rate: Double, mult: Double)? {
        data.draftCalc(draft)
    }

    private func delete() {
        guard isEdit, let id = draft.shiftId else { return }
        if !delArmed {
            delArmed = true
            Haptics.warning()
            return
        }
        data.deleteShift(id)
        toast.show(L10n.t("Shift deleted"))
        dismiss()
    }
}
