//
//  RecordingView.swift
//  ClimbPulse
//
//  The screen during a recording: finger guidance, live heart rate, countdown and waveform.
//  When a recording cannot go on, it says why and offers to try again.
//

import SwiftUI
import AVFoundation

struct RecordingView: View {
    @ObservedObject var recording: RecordingSession
    let onFinish: (Measurement) -> Void
    let onCancel: () -> Void
    
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    
    private var recorder: PulseRecorder { recording.recorder }
    
    var body: some View {
        Group {
            if case .failed(let problem) = recorder.phase {
                RecordingProblemView(problem: problem, onRetry: recording.start, onClose: onCancel)
            } else {
                content
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .foregroundStyle(.white)
        .background(background.ignoresSafeArea())
        .onAppear(perform: recording.start)
        .onDisappear(perform: recording.cancel)
        .onChange(of: recorder.phase) { _, phase in
            if case .finished(let measurement) = phase { onFinish(measurement) }
        }
        .onChange(of: guidance.title) { _, title in
            AccessibilityNotification.Announcement(title).post()
        }
    }
    
    private var content: some View {
        GeometryReader { screen in
            ScrollView {
                if verticalSizeClass == .compact {
                    HStack(spacing: 32) {
                        ring(size: min(280, screen.size.height * 0.85))
                        VStack(spacing: 16) {
                            guidanceText
                            countdown
                            PPGWaveformView(samples: recorder.waveform)
                                .frame(height: 80)
                        }
                    }
                    .padding(.horizontal, 24)
                    .frame(minHeight: screen.size.height)
                } else {
                    VStack(spacing: 20) {
                        guidanceText
                        ring(size: min(280, screen.size.height * 0.36))
                        countdown
                        PPGWaveformView(samples: recorder.waveform)
                            .frame(height: min(180, screen.size.height * 0.2))
                    }
                    .padding(20)
                    .frame(minHeight: screen.size.height)
                }
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }
    
    // MARK: - Parts
    
    private var guidance: (title: String, detail: String) {
        switch recorder.phase {
        case .waitingForFinger:
            ("Cover the Camera and Flash", "Rest the pad of your index finger lightly on the main camera and the flash.")
        case .findingPulse:
            ("Finding Your Pulse…", "Press lightly and hold still.")
        case .measuring, .finished, .failed:
            ("Hold Still", recorder.liveReading?.quality == .good
                ? "The signal looks good."
                : "The signal is noisy. Press more lightly.")
        }
    }
    
    private var guidanceText: some View {
        VStack(spacing: 6) {
            Text(guidance.title)
                .font(.system(.title2, design: .rounded, weight: .bold))
            // Room for two lines, so that nothing jumps when the text changes.
            Text(guidance.detail)
                .font(.system(.subheadline, design: .rounded, weight: .medium))
                .foregroundStyle(.white.opacity(0.85))
                .lineLimit(2, reservesSpace: true)
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
    }
    
    private func ring(size: CGFloat) -> some View {
        BPMPreviewRing(
            session: recording.preview,
            bpm: recorder.liveReading.map { Int($0.bpm.rounded()) },
            progress: recorder.elapsed / PulseRecorder.duration,
            size: size
        )
    }
    
    private var countdown: some View {
        HStack {
            RoundButton(icon: "xmark", label: "Cancel", action: onCancel)
            Spacer()
            ZStack {
                VStack(spacing: 0) {
                    Text("\(recorder.secondsLeft)")
                        .font(.system(size: 56, weight: .bold, design: .rounded))
                        .monospacedDigit()
                    Text("seconds left")
                        .font(.system(.subheadline, design: .rounded, weight: .medium))
                        .foregroundStyle(.white.opacity(0.85))
                }
                .accessibilityElement(children: .combine)
                .opacity(recorder.phase == .measuring ? 1 : 0)
                
                if recorder.phase == .findingPulse {
                    ProgressView()
                        .controlSize(.large)
                        .tint(.white)
                }
            }
            Spacer()
            RoundButton(icon: "stop.fill", label: "Finish now", action: recording.finishEarly)
                .disabled(!recorder.canFinishEarly)
                .opacity(recorder.canFinishEarly ? 1 : 0.35)
        }
    }
    
    private var background: LinearGradient {
        LinearGradient(
            colors: colorScheme == .dark
                ? [.brandNavy, .brandBlue.opacity(0.75)]
                : [.brandBlue, .brandBlue.opacity(0.65), .brandOrange.opacity(0.6)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

// MARK: - Supporting Views

/// Shown instead of the recording when it cannot go on.
struct RecordingProblemView: View {
    let problem: RecordingProblem
    let onRetry: () -> Void
    let onClose: () -> Void
    
    @Environment(\.openURL) private var openURL
    
    var body: some View {
        GeometryReader { screen in
            ScrollView {
                VStack(spacing: 20) {
                    Image(systemName: icon)
                        .font(.system(size: 56))
                        .accessibilityHidden(true)
                    
                    Text(problem.title)
                        .font(.system(.title, design: .rounded, weight: .bold))
                        .fixedSize(horizontal: false, vertical: true)
                    
                    Text(problem.advice)
                        .font(.system(.body, design: .rounded))
                        .foregroundStyle(.white.opacity(0.9))
                        .fixedSize(horizontal: false, vertical: true)
                    
                    VStack(spacing: 12) {
                        if problem == .accessDenied {
                            primaryButton("Open Settings") {
                                if let settings = URL(string: UIApplication.openSettingsURLString) { openURL(settings) }
                            }
                        } else if problem != .noCamera {
                            primaryButton("Try Again", action: onRetry)
                        }
                        Button("Close", action: onClose)
                            .font(.system(.headline, design: .rounded))
                            .padding(12)
                    }
                    .padding(.top, 12)
                }
                .multilineTextAlignment(.center)
                .padding(32)
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity, minHeight: screen.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }
    
    private func primaryButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(.headline, design: .rounded))
                .foregroundStyle(Color.brandNavy)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(.white, in: RoundedRectangle(cornerRadius: 14))
        }
    }
    
    private var icon: String {
        switch problem {
        case .accessDenied, .noCamera, .cameraFailed: "video.slash.fill"
        case .interrupted: "pause.circle.fill"
        case .noFinger: "hand.point.up.left.fill"
        case .noPulse: "heart.slash.fill"
        }
    }
}

private struct RoundButton: View {
    let icon: String
    let label: String
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .bold))
                .frame(width: 48, height: 48)
                .background(.white.opacity(0.18), in: Circle())
                .overlay(Circle().stroke(.white.opacity(0.35), lineWidth: 1))
        }
        .accessibilityLabel(label)
    }
}

/// The live camera picture with the heart rate on top, so people see which lens to cover.
private struct BPMPreviewRing: View {
    let session: AVCaptureSession?
    let bpm: Int?
    let progress: Double
    let size: CGFloat
    
    var body: some View {
        ZStack {
            CameraPreviewView(session: session)
                .overlay(LinearGradient(
                    colors: [.black.opacity(0.45), .red.opacity(0.2)],
                    startPoint: .top,
                    endPoint: .bottom
                ))
                .clipShape(Circle())
                .accessibilityHidden(true)
            
            Circle()
                .stroke(.white.opacity(0.22), lineWidth: 12)
            
            Circle()
                .trim(from: 0, to: min(max(progress, 0), 1))
                .stroke(
                    AngularGradient(colors: [.brandOrange, .brandYellow, .brandOrange], center: .center),
                    style: StrokeStyle(lineWidth: 14, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
            
            VStack(spacing: 2) {
                Image(systemName: "heart.fill")
                    .font(.system(size: size * 0.1, weight: .semibold))
                    .accessibilityHidden(true)
                Text(bpm.map(String.init) ?? "--")
                    .font(.system(size: size * 0.22, weight: .bold, design: .rounded))
                    .contentTransition(.numericText())
                Text("BPM")
                    .font(.system(size: size * 0.065, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.85))
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Heart rate")
            .accessibilityValue(bpm.map { "\($0) beats per minute" } ?? "Not found yet")
        }
        .frame(width: size, height: size)
        .shadow(color: .brandYellow.opacity(0.35), radius: 18, y: 10)
    }
}

#Preview {
    RecordingView(recording: RecordingSession(), onFinish: { _ in }, onCancel: {})
}

#Preview("Problem") {
    RecordingProblemView(problem: .noPulse, onRetry: {}, onClose: {})
        .foregroundStyle(.white)
        .background(Color.brandBlue)
}
