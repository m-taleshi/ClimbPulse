//
//  Report.swift
//  ClimbPulse
//

import CoreTransferable
import SwiftUI
import UniformTypeIdentifiers

/// One or two measurements with all plots on a page of paper. It is only made when the person
/// shares it, and the app itself sends it nowhere.
struct Report {
    /// One measurement, or both of a comparison.
    let measurements: [Measurement]
    let comparison: Comparison?
    let date: Date
    /// How hard the activity was, in words only. The numbers behind them would tell the age.
    var intensity: String?
    
    init(_ measurement: Measurement) {
        measurements = [measurement]
        comparison = nil
        date = measurement.timestamp
    }
    
    init(_ comparison: Comparison) {
        measurements = comparison.measurements
        self.comparison = comparison
        date = comparison.second.timestamp
    }
    
    /// The name of the file, such as "ClimbPulse 2026-12-22 22.49". Files sort by it.
    nonisolated var name: String {
        let format: Date.FormatString = """
            \(year: .defaultDigits)-\(month: .twoDigits)-\(day: .twoDigits) \
            \(hour: .twoDigits(clock: .twentyFourHour, hourCycle: .zeroBased)).\(minute: .twoDigits)
            """
        let style = Date.VerbatimFormatStyle(format: format, timeZone: .current, calendar: Calendar(identifier: .gregorian))
        return "ClimbPulse \(date.formatted(style))"
    }
    
    nonisolated static let a4 = CGSize(width: 595, height: 842)
    nonisolated static let usLetter = CGSize(width: 612, height: 792)
    
    /// The paper that people use in the region of this iPhone.
    nonisolated static var usualPaper: CGSize { Locale.current.measurementSystem == .us ? usLetter : a4 }
    
    /// A PDF with one page, always in light colors.
    @MainActor
    func pdf(on paper: CGSize = usualPaper) -> Data {
        let page = ReportPage(report: self)
            .frame(width: paper.width * ReportPage.scale, height: paper.height * ReportPage.scale)
            .environment(\.colorScheme, .light)
            .environment(\.dynamicTypeSize, .large)
        
        let file = NSMutableData()
        ImageRenderer(content: page).render { size, draw in
            var box = CGRect(origin: .zero, size: paper)
            guard let consumer = CGDataConsumer(data: file),
                  let context = CGContext(consumer: consumer, mediaBox: &box, nil) else { return }
            context.beginPDFPage(nil)
            context.scaleBy(x: paper.width / size.width, y: paper.height / size.height)
            draw(context)
            context.endPDFPage()
            context.closePDF()
        }
        return file as Data
    }
}

extension Report: Transferable {
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .pdf) { report in
            await report.pdf()
        }
        .suggestedFileName { $0.name + ".pdf" }
    }
}

/// Shares the report of a measurement or of a test.
struct ShareReportButton: View {
    let report: Report
    
    @AppStorage(ProfileKey.birthDate) private var birthDate: Double?
    
    var body: some View {
        let report = completeReport
        ShareLink("Share Report", item: report, preview: SharePreview(report.name, icon: Image(.appLogo)))
    }
    
    private var completeReport: Report {
        var report = report
        report.intensity = report.comparison?.intensityWords(birthDate: birthDate)
        return report
    }
}
