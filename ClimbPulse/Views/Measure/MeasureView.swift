//
//  MeasureView.swift
//  ClimbPulse
//
//  The first tab: the last test, and the two ways to measure.
//

import SwiftUI

struct MeasureView: View {
    private enum Flow: Identifiable {
        case test(goingOnWith: Measurement?)
        case single(result: Measurement?)
        
        var id: Bool {
            if case .test = self { true } else { false }
        }
    }
    
    @Environment(MeasurementStore.self) private var store
    @State private var flow: Flow?
    @State private var showsHelp = false
    
    var body: some View {
        let test = Comparison.tests(in: store.measurements).first
        let unfinished = Comparison.unfinishedTest(in: store.measurements, running: .current)
        
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    if let test {
                        LastTest(test: test)
                    } else {
                        Welcome()
                    }
                    if let last = store.measurements.first, test?.measurements.contains(last) != true {
                        PageSection(title: "Last Measurement") {
                            NavigationLink {
                                MeasurementDetailView(id: last.id)
                            } label: {
                                MeasurementRow(measurement: last, showsDay: true)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .readableColumn()
                .padding(.vertical, 8)
            }
            .pageBackground()
            .bottomActions {
                ActionPair {
                    ActionButton(title: unfinished == nil ? "Before & After" : "Continue Test") {
                        flow = .test(goingOnWith: unfinished)
                    }
                    ActionButton(title: "Measure Once", isProminent: false) {
                        flow = .single(result: nil)
                    }
                }
            }
            .pageTitle("ClimbPulse")
            .toolbar {
                Button("How It Works", systemImage: "info.circle") { showsHelp = true }
            }
            .sheet(isPresented: $showsHelp) {
                NavigationStack { HowItWorksView(showsClose: true) }
            }
            .fullScreenCover(item: $flow) { flow in
                switch flow {
                case .test(let before): TestFlowView(goingOnWith: before) { self.flow = nil }
                case .single(let result): MeasurementFlowView(result: result) { self.flow = nil }
                }
            }
        }
        .onAppear {
            if let result = launchResult { flow = .single(result: result) }
            // The app was closed during an activity. Go straight back to its clock.
            if let unfinished, unfinished.id == RunningActivity.current?.before { flow = .test(goingOnWith: unfinished) }
        }
    }
    
    /// A synthetic result to open with. Always nil outside UI tests.
    private var launchResult: Measurement? {
        #if DEBUG
        return UITestFixtures.launchResult
        #else
        return nil
        #endif
    }
}

/// Before the first test: what the app is for.
private struct Welcome: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Take your pulse.\nGet moving.\nTake it again.")
                .font(.display(.title))
                .fixedSize(horizontal: false, vertical: true)
            StairChart.example(height: 230)
            Text("Rest a fingertip on the camera for 30 seconds before stairs, a run, or any other activity, and again right after it. ClimbPulse shows both heart rates side by side.")
                .foregroundStyle(Color.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(Color.ink)
    }
}

/// The newest test. It opens the comparison.
private struct LastTest: View {
    let test: Comparison
    
    var body: some View {
        NavigationLink {
            ComparisonView(comparison: test)
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Your last test")
                        .font(.display(.title2))
                    FlowLayout(spacing: 14, lineSpacing: 2) {
                        Text(test.second.timestamp.relativeDayAndTime)
                        ActivityTimeLabel(comparison: test)
                    }
                    .foregroundStyle(Color.inkSoft)
                }
                StairChart(test)
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(test.summary).font(.title3)
                        if let note = test.second.note {
                            Text(note).foregroundStyle(Color.inkSoft)
                        }
                    }
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 12)
                    Image(systemName: "chevron.right")
                        .font(.headline)
                        .foregroundStyle(Color.inkSoft)
                        .accessibilityHidden(true)
                }
            }
            .foregroundStyle(Color.ink)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityHint("Shows the comparison")
    }
}
