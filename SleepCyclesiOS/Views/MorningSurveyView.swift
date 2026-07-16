import SwiftUI
import SwiftData
import SleepCore

/// Утренний опрос: оценка сна, самочувствие, заметка. Занимает секунд десять.
struct MorningSurveyView: View {
    @Bindable var session: SleepSessionRecord
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    @State private var rating: Int?
    @State private var restedness: Restedness?
    @State private var note = ""

    private static let ratingEmoji = ["😫", "😕", "😐", "🙂", "😌"]

    var body: some View {
        NavigationStack {
            Form {
                Section("Как вам спалось?") {
                    HStack(spacing: 12) {
                        ForEach(1...5, id: \.self) { value in
                            Button {
                                rating = value
                            } label: {
                                Text(Self.ratingEmoji[value - 1])
                                    .font(.system(size: 32))
                                    .opacity(rating == nil || rating == value ? 1 : 0.35)
                                    .scaleEffect(rating == value ? 1.2 : 1)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .animation(.snappy, value: rating)
                }

                Section("Чувствуете себя отдохнувшим?") {
                    Picker("Самочувствие", selection: $restedness) {
                        Text("Да").tag(Restedness.rested as Restedness?)
                        Text("Частично").tag(Restedness.partial as Restedness?)
                        Text("Разбит").tag(Restedness.tired as Restedness?)
                    }
                    .pickerStyle(.segmented)
                }

                Section("Заметка (необязательно)") {
                    TextField("Например: поздно поужинал", text: $note, axis: .vertical)
                }

                Section {
                    LabeledContent("Сон", value: SleepFormat.hoursMinutes(session.summary.sleepDuration))
                    LabeledContent("Циклов", value: "\(session.cyclesSlept)")
                    if session.interruptions > 0 {
                        LabeledContent("Пробуждений за ночь", value: "\(session.interruptions)")
                    }
                } header: {
                    Text("Прошедшая ночь")
                }
            }
            .navigationTitle("Доброе утро!")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Сохранить") { save() }
                        .disabled(rating == nil || restedness == nil)
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("Позже") { dismiss() }
                }
            }
            .onAppear {
                // Быстрая оценка с часов, если была.
                rating = session.qualityRating
            }
        }
    }

    private func save() {
        session.qualityRating = rating
        session.restedness = restedness
        session.note = note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : note
        try? context.save()
        dismiss()
    }
}
