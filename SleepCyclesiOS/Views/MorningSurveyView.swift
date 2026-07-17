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
    @State private var didSave = false

    static let ratingEmoji = ["😫", "😕", "😐", "🙂", "😌"]

    var body: some View {
        NavigationStack {
            Form {
                Section("Как вам спалось?") {
                    HStack(spacing: 14) {
                        ForEach(1...5, id: \.self) { value in
                            Button {
                                rating = value
                            } label: {
                                Text(Self.ratingEmoji[value - 1])
                                    .font(.system(size: 38))
                                    .opacity(rating == nil || rating == value ? 1 : 0.35)
                                    .scaleEffect(rating == value ? 1.18 : 1)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Оценка \(value) из 5")
                            .accessibilityAddTraits(rating == value ? .isSelected : [])
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .animation(.snappy, value: rating)
                    .listRowBackground(Color.cardFill)
                }

                Section("Чувствуете себя отдохнувшим?") {
                    Picker("Самочувствие", selection: $restedness) {
                        Text("Да").tag(Restedness.rested as Restedness?)
                        Text("Частично").tag(Restedness.partial as Restedness?)
                        Text("Разбит").tag(Restedness.tired as Restedness?)
                    }
                    .pickerStyle(.segmented)
                    .listRowBackground(Color.cardFill)
                }

                Section("Заметка (необязательно)") {
                    TextField("Например: поздно поужинал", text: $note, axis: .vertical)
                        .listRowBackground(Color.cardFill)
                }

                Section {
                    LabeledContent("Сон", value: SleepFormat.hoursMinutes(session.summary.sleepDuration))
                        .listRowBackground(Color.cardFill)
                    LabeledContent("Циклов", value: "\(session.cyclesSlept)")
                        .listRowBackground(Color.cardFill)
                    if session.interruptions > 0 {
                        LabeledContent("Пробуждений за ночь", value: "\(session.interruptions)")
                            .listRowBackground(Color.cardFill)
                    }
                } header: {
                    Text("Прошедшая ночь")
                }
            }
            .scrollContentBackground(.hidden)
            .background(LinearGradient.nightSky.ignoresSafeArea())
            .navigationTitle("Доброе утро!")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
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
            .sensoryFeedback(.selection, trigger: rating)
            .sensoryFeedback(.success, trigger: didSave)
            .preferredColorScheme(.dark)
            .tint(.accentViolet)
        }
    }

    private func save() {
        session.qualityRating = rating
        session.restedness = restedness
        session.note = note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : note
        try? context.save()
        didSave = true
        dismiss()
    }
}
