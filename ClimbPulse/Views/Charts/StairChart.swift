//
//  StairChart.swift
//  ClimbPulse
//

import SwiftUI

/// Measurements as the landings of a staircase, with the heart on the highest one.
struct StairChart: View {
    struct Landing: Identifiable, Equatable {
        let id: Int
        let title: String
        /// The marks of the other charts, so that a measurement is recognised there.
        let label: RecordingLabel?
        let value: Int
        /// A landing that was not reached. The stairs up to it are pale.
        var isAhead = false
    }
    
    let landings: [Landing]
    /// False for the drawing on an empty Measure tab: the heights are only an example.
    var showsValues = true
    /// A small change needs less.
    var maximumHeight: CGFloat = 300
    
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .largeTitle) private var numberSize = 38
    @State private var isDrawn = false
    @State private var heartHasLanded = false
    @State private var beats = 0
    
    private let lineWidth: CGFloat = 9
    private let heartSize: CGFloat = 38
    private let stepWidth: CGFloat = 24
    
    var body: some View {
        GeometryReader { geometry in
            let area = drawingArea(in: geometry.size)
            let profile = StairProfile(values: landings.map(\.value), in: area, stepWidth: stepWidth)
            
            if climbed.count < landings.count {
                line(through: landings.count - 1, in: area).stroke(Color.hairline, style: lineStyle)
            }
            line(through: climbed.count - 1, in: area)
                .trim(from: 0, to: isDrawn ? 1 : 0)
                .stroke(Color.ink, style: lineStyle)
            
            ForEach(Array(zip(landings, profile.landings)), id: \.0.id) { landing, point in
                texts(landing, width: profile.landingWidth)
                    .position(x: point.x, y: point.y)
                    .opacity(isDrawn ? 1 : 0)
                    .animation(.settle.delay(reduceMotion ? 0 : 0.25 + 0.22 * Double(landing.id)), value: isDrawn)
            }
            
            if let top = highest, let point = profile.landings.dropFirst(top.id).first {
                BeatingHeart(beats: beats)
                    .frame(width: heartSize, height: heartSize)
                    .position(x: point.x, y: point.y - lineWidth / 2 - (showsValues ? numberHeight + 6 : 6) - heartSize / 2)
                    .offset(y: heartHasLanded || reduceMotion ? 0 : -46)
                    .opacity(heartHasLanded ? 1 : 0)
            }
        }
        .containerRelativeFrame(.vertical) { screen, _ in
            // On a small phone the chart leaves room for the text around it.
            min(neededHeight, maximumHeight, max(screen * 0.52, 180))
        }
        .chartTextSize()
        .task(id: landings, animate)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }
    
    private var climbed: [Landing] { landings.filter { !$0.isAhead } }
    private var highest: Landing? { climbed.max { $0.value < $1.value } }
    private var lineStyle: StrokeStyle { StrokeStyle(lineWidth: lineWidth, lineJoin: .miter) }
    
    private func line(through landing: Int, in area: CGRect) -> StairLineBetweenEdges {
        StairLineBetweenEdges(values: landings.map(\.value), lastLanding: landing, area: area, stepWidth: stepWidth)
    }
    
    private var numberHeight: CGFloat { numberSize * 1.05 }
    /// For a number above the highest line, and for the heart when it stands there or close below.
    private var roomAbove: CGFloat {
        (showsValues ? numberHeight : 0) + lineWidth + (heartIsNearTheTop ? heartSize + 12 : 0)
    }
    
    private var heartIsNearTheTop: Bool {
        let values = landings.map(\.value)
        guard let top = values.max(), let bottom = values.min(), let highest else { return true }
        return Double(top - highest.value) < 0.35 * Double(top - bottom) || top == bottom
    }
    
    /// For a title below the line.
    private let roomBelow: CGFloat = 40
    
    private var neededHeight: CGFloat {
        let values = landings.map(\.value)
        let change = (values.max() ?? 0) - (values.min() ?? 0)
        return roomAbove + roomBelow + max(CGFloat(change) * StairProfile.largestScale, 20)
    }
    
    private func drawingArea(in size: CGSize) -> CGRect {
        let height = max(size.height - roomAbove - roomBelow, 20)
        return CGRect(x: 0, y: roomAbove, width: size.width, height: height)
    }
    
    /// The number stands on the landing, the title hangs under it.
    private func texts(_ landing: Landing, width: CGFloat) -> some View {
        VStack(spacing: lineWidth + 8) {
            Text(landing.value, format: .number)
                .font(.display(size: numberSize))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(height: numberHeight, alignment: .bottom)
                .opacity(showsValues ? 1 : 0)
            HStack(spacing: 5) {
                if let label = landing.label {
                    LabelMark(label: label)
                }
                Text(landing.title)
                    .font(.subheadline.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .lineLimit(landing.isAhead ? 2 : 1)
                    .minimumScaleFactor(0.7)
            }
            .frame(height: numberHeight, alignment: .top)
        }
        .foregroundStyle(landing.isAhead ? Color.inkSoft : Color.ink)
        .frame(width: max(width - 8, 0))
    }
    
    private func animate() async {
        guard !reduceMotion else {
            withAnimation(.easeInOut(duration: 0.3)) { (isDrawn, heartHasLanded) = (true, true) }
            return
        }
        (isDrawn, heartHasLanded) = (false, false)
        withAnimation(.easeInOut(duration: 0.9)) { isDrawn = true }
        try? await Task.sleep(for: .seconds(0.75))
        withAnimation(.hop) { heartHasLanded = true }
        for _ in 0..<3 {
            try? await Task.sleep(for: .seconds(0.8))
            if Task.isCancelled { return }
            beats += 1
        }
    }
    
    private var accessibilityText: String {
        guard showsValues else { return "A test has two measurements: before and after an activity." }
        return landings
            .map { "\($0.title), \($0.isAhead ? "about " : "")\($0.value) beats per minute" }
            .joined(separator: ". ")
    }
}

/// The stair line inside a part of the view, up to the end of one landing.
private nonisolated struct StairLineBetweenEdges: Shape {
    let values: [Int]
    let lastLanding: Int
    let area: CGRect
    let stepWidth: CGFloat
    
    func path(in rect: CGRect) -> Path {
        let profile = StairProfile(values: values, in: area, stepWidth: stepWidth)
        return Path { $0.addLines(profile.corners(through: lastLanding)) }
    }
}

extension StairChart {
    /// - Parameter highest: The highest heart rate expected at this age. The stairs go on up to it.
    init(_ comparison: Comparison, highest: Int? = nil) {
        let measured = comparison.measurements.enumerated().map { index, measurement in
            Landing(
                id: index,
                title: comparison.name(of: measurement),
                label: measurement.label,
                value: measurement.bpmAtStart
            )
        }
        let ahead = highest.map { Landing(id: measured.count, title: "Expected max", label: nil, value: $0, isAhead: true) }
        landings = measured + [ahead].compactMap { $0 }.filter { $0.value > comparison.second.bpmAtStart }
    }
    
    /// Before and After without numbers, for a time when there is no test yet.
    static func example(height: CGFloat) -> StairChart {
        StairChart(
            landings: [
                Landing(id: 0, title: "Before", label: .before, value: 62),
                Landing(id: 1, title: "After", label: .after, value: 142)
            ],
            showsValues: false,
            maximumHeight: height
        )
    }
}

#Preview("Test") {
    StairChart(landings: [
        .init(id: 0, title: "Before", label: .before, value: 62),
        .init(id: 1, title: "After", label: .after, value: 126)
    ])
    .background(Color.paper)
}

#Preview("Small change") {
    StairChart(landings: [
        .init(id: 0, title: "First", label: .resting, value: 61),
        .init(id: 1, title: "Second", label: .resting, value: 58)
    ])
    .background(Color.paper)
}
