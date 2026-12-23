//
//  IntensityText.swift
//  ClimbPulse
//

import SwiftUI

/// The main result of a comparison in words: how hard the activity was for the heart. Two
/// measurements that are not a test, or a person without a birth month, get the change instead.
struct IntensityText: View {
    let comparison: Comparison
    
    @AppStorage(ProfileKey.birthDate) private var birthDate: Double?
    @State private var showsExplanation = false
    @State private var asksForBirthMonth = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            switch comparison.intensity(birthDate: birthDate) {
            case _ where !comparison.isTest:
                change
            case .success(let intensity):
                title(intensity.words, text: intensity.explanation)
                remark([comparison.remark(on: intensity), comparison.startText].compactMap { $0 }.joined(separator: " "))
                button("How is this estimated?") { showsExplanation = true }
                    .sheet(isPresented: $showsExplanation) { IntensitySheet(intensity: intensity) }
            case .failure(let obstacle):
                change
                if obstacle == .noBirthMonth {
                    button("Add your birth month to see how hard this was for your heart") { asksForBirthMonth = true }
                } else if let text = comparison.text(about: obstacle) {
                    remark(text)
                }
            }
        }
        .sheet(isPresented: $asksForBirthMonth) {
            BirthMonthSheet(birthDate: $birthDate).presentationDetents([.medium])
        }
    }
    
    @ViewBuilder
    private var change: some View {
        let names = comparison.measurements.map(comparison.name)
        title(comparison.signedChange, text: "From \(names[0]) to \(names[1]).")
        if let start = comparison.startText { remark(start) }
    }
    
    private func title(_ title: String, text: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.display(.title))
                .foregroundStyle(Color.ink)
            Text(text).foregroundStyle(Color.ink)
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
    }
    
    private func remark(_ text: String) -> some View {
        Text(text)
            .foregroundStyle(Color.inkSoft)
            .fixedSize(horizontal: false, vertical: true)
    }
    
    private func button(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .underline()
                .multilineTextAlignment(.leading)
                .frame(minHeight: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .foregroundStyle(Color.ink)
    }
}

private extension Comparison {
    /// The one thing to know about this estimate.
    func remark(on intensity: Intensity) -> String {
        if measurements.contains(where: { $0.quality == .noisy }) {
            return "One of the signals was noisy, so this can be wrong."
        }
        guard intensity.isAtLeast else { return "While you moved, your heart rate was probably higher." }
        let slowsDown = "The heart slows down quickly, so the activity was probably harder than this."
        guard second.isStartKnown else { return slowsDown }
        return delay.map { "You measured \($0.inWords) after you stopped. \(slowsDown)" }
            ?? "ClimbPulse does not know when you stopped. \(slowsDown)"
    }
    
    func text(about obstacle: Intensity.Obstacle) -> String? {
        switch obstacle {
        case .noBirthMonth, .noRise: nil
        case .tooYoung: "ClimbPulse estimates how hard an activity was for adults only."
        case .notAtRest: "Your heart was already fast before, so ClimbPulse cannot tell how hard the activity was."
        case .tooLate where !second.isStartKnown: "This rise is too small to tell how hard the activity was."
        case .tooLate:
            delay.map { "You measured \($0.inWords) after you stopped. That is too late to tell how hard the activity was." }
                ?? "ClimbPulse does not know when you stopped, and this rise is too small to tell how hard the activity was."
        }
    }
}

/// What the words mean and how sure they are.
private struct IntensitySheet: View {
    let intensity: Intensity
    
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    levels.padding(.bottom, 10)
                    ForEach(explanation, id: \.self) { text in
                        Text(text).fixedSize(horizontal: false, vertical: true)
                    }
                }
                .foregroundStyle(Color.ink)
                .readableColumn()
                .padding(.vertical, 16)
            }
            .pageBackground()
            .navigationTitle("How Hard It Was")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") { dismiss() }
                }
            }
        }
        .tint(.ink)
    }
    
    /// The hardest level is on top, like the highest step.
    private var levels: some View {
        VStack(spacing: 0) {
            ForEach(Intensity.Level.allCases.reversed(), id: \.self) { level in
                let isReached = intensity.levels.contains(level)
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Image(systemName: "heart.fill")
                        .foregroundStyle(Color.heart)
                        .opacity(isReached ? 1 : 0)
                        .accessibilityHidden(true)
                    Text(level.capitalizedName)
                        .fontWeight(isReached ? .semibold : .regular)
                    Spacer(minLength: 0)
                    Text(level.range)
                }
                .foregroundStyle(isReached ? Color.ink : Color.inkSoft)
                .padding(.vertical, 10)
                .overlay(alignment: .bottom) { Color.hairline.frame(height: 1) }
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(isReached ? .isSelected : [])
            }
        }
    }
    
    private var explanation: [String] {
        [
            """
            The way from your heart rate before (\(intensity.before) BPM) to the highest one expected at your age \
            (around \(intensity.roundedHighest) BPM) is \(1.wholePercent). After the activity you were at \
            \(intensity.after) BPM, which is about \(intensity.roundedShare)\(intensity.share < 1 ? "" : " or more").
            """,
            """
            The highest heart rate is estimated as 208 minus 0.7 times your age. Yours can easily be 10 BPM higher or \
            lower. When that changes the word, you see two words, or the lower one after "At least".
            """,
            """
            The estimate is too low when you wait before you measure, after a very short activity, and with some \
            heart medicines, such as beta blockers. Heat makes it higher. It says little about strength training.
            """,
            """
            The limits are those of the American College of Sports Medicine. This is a rough estimate and not a \
            medical test.
            """
        ]
    }
}

private extension Intensity.Level {
    /// "40 to 59%"
    var range: String {
        guard let next = Self(rawValue: rawValue + 1) else { return "\(start.wholePercent) or more" }
        guard self != .veryLight else { return "Under \(next.start.wholePercent)" }
        return "\(Int((start * 100).rounded())) to \((next.start - 0.01).wholePercent)"
    }
}
