//
//  RecordingView.swift
//  ClimbPulse
//
//  The screen during a recording. First it shows where the finger goes, then the heart rate
//  and how much time is left. It is dark in both appearances: only the light of the camera counts.
//

import SwiftUI

struct RecordingView: View {
    /// The stage of a guided test. Nil for a single measurement.
    var stage: ActivityTest.Stage?
    let onFinish: (Measurement) -> Void
    let onCancel: () -> Void
    
    @State private var recording = RecordingSession()
    @AppStorage(RecordingLength.key) private var length = RecordingLength.usual
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(\.dynamicTypeSize) private var typeSize
    
    private var isMeasuring: Bool {
        switch recording.phase {
        case .measuring, .finished: true
        case .waitingForFinger, .findingPulse, .failed: false
        }
    }
    
    private var hasFailed: Bool {
        if case .failed = recording.phase { true } else { false }
    }
    
    var body: some View {
        Group {
            if case .failed(let problem) = recording.phase {
                RecordingProblemView(problem: problem, onRetry: start, onClose: onCancel)
            } else {
                page
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.paper.ignoresSafeArea())
        .environment(\.colorScheme, .dark)
        .statusBarHidden()
        .keepsScreenAwake(!hasFailed)
        .onAppear(perform: start)
        .onDisappear(perform: recording.cancel)
        .onChange(of: recording.phase) { _, phase in
            if case .finished(let measurement) = phase { onFinish(measurement) }
        }
        .onChange(of: guidance.title) { _, title in
            AccessibilityNotification.Announcement(title).post()
        }
    }
    
    private func start() {
        recording.start(for: stage, lasting: length)
    }
    
    private var page: some View {
        let isCompact = verticalSizeClass == .compact
        // One layout that changes. With two, turning the phone would replace the camera image.
        let layout = isCompact
            ? AnyLayout(HStackLayout(spacing: 40))
            : AnyLayout(VStackLayout(alignment: .leading, spacing: 16))
        return VStack(spacing: 0) {
            topBar
            GeometryReader { screen in
                ScrollView {
                    layout {
                        VStack(alignment: .leading, spacing: 20) {
                            headline
                            if isCompact { countdown }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        VStack(spacing: isCompact ? 8 : 16) {
                            stairs
                            pulse.frame(height: isCompact ? 56 : 88)
                        }
                        if !isCompact { countdown }
                    }
                    .readableColumn()
                    .padding(.vertical, 12)
                    .frame(minHeight: screen.size.height)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
        }
    }
    
    // MARK: - Parts
    
    private var topBar: some View {
        ZStack {
            if let stage {
                Text(stage.label.shortName)
                    .font(.display(.headline))
                    .foregroundStyle(Color.ink)
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    .accessibilityAddTraits(.isHeader)
            }
            SymbolButton(title: "Cancel", symbol: "xmark", action: onCancel)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }
    
    /// Room for the large number and for two lines of help, so that nothing jumps.
    private var headline: some View {
        ZStack(alignment: .leading) {
            if isMeasuring {
                VStack(alignment: .leading, spacing: 0) {
                    HeartRateText(bpm: recording.bpm)
                    help
                }
                .transition(.nextStep(reduceMotion: reduceMotion))
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    Text(guidance.title)
                        .font(.display(.title))
                        .fixedSize(horizontal: false, vertical: true)
                    help
                }
                .transition(.nextStep(reduceMotion: reduceMotion))
            }
        }
        .foregroundStyle(Color.ink)
        .frame(maxWidth: .infinity, minHeight: 150, alignment: .leading)
        .animation(.settle, value: isMeasuring)
    }
    
    private var help: some View {
        Text(guidance.detail)
            .font(.title3)
            .foregroundStyle(Color.inkSoft)
            .lineLimit(3)
            .frame(maxWidth: .infinity, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
    }
    
    private var stairs: some View {
        CountdownStairs(
            progress: isMeasuring ? 1 - Double(recording.secondsLeft) / length.seconds : nil,
            heartSize: 52
        ) {
            BeatingHeart(beats: recording.beats, camera: recording.preview, showsCamera: !isMeasuring)
        }
        .frame(minHeight: 170)
    }
    
    private var pulse: some View {
        PulseLine(recording: recording)
            .opacity(recording.phase == .waitingForFinger ? 0 : 1)
            .animation(.settle, value: recording.phase == .waitingForFinger)
    }
    
    private var countdown: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: 16))
        return layout {
            Text(timeLeft)
                .font(.title3.weight(.semibold))
                .monospacedDigit()
                .contentTransition(.numericText(countsDown: true))
                .animation(.settle, value: recording.secondsLeft)
                .accessibilityLabel(spokenTimeLeft)
                .foregroundStyle(Color.ink)
                .opacity(isMeasuring ? 1 : 0)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button("Finish Now", action: recording.finishEarly)
                .font(.headline)
                .foregroundStyle(Color.ink)
                .glassButton()
                .controlSize(.large)
                .opacity(recording.canFinishEarly ? 1 : 0)
                .disabled(!recording.canFinishEarly)
                .animation(.settle, value: recording.canFinishEarly)
        }
        .frame(minHeight: 52)
    }
    
    /// "24 seconds left", or "2:24 left" when the recording takes more than a minute.
    private var timeLeft: String {
        guard length.seconds > 60 else { return "\(recording.secondsLeft) seconds left" }
        return "\(Duration.seconds(recording.secondsLeft).formatted(.time(pattern: .minuteSecond))) left"
    }
    
    private var spokenTimeLeft: String {
        "\(Duration.seconds(recording.secondsLeft).formatted(.units(allowed: [.minutes, .seconds], width: .wide))) left"
    }
    
    private var guidance: (title: String, detail: String) {
        switch recording.phase {
        case .waitingForFinger:
            ("Cover the Camera and Flash", "Rest the pad of your index finger lightly on the main camera and the flash.")
        case .findingPulse:
            ("Finding Your Pulse…", "Press lightly and hold still.")
        case .measuring, .finished, .failed:
            ("Hold Still", recording.quality == .good
                ? "Hold still. The signal looks good."
                : "The signal is noisy. Press more lightly.")
        }
    }
}

#Preview {
    RecordingView(stage: .before, onFinish: { _ in }, onCancel: {})
}
