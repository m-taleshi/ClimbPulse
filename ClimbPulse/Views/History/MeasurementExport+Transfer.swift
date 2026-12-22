//
//  MeasurementExport+Transfer.swift
//  ClimbPulse
//

import CoreTransferable
import UniformTypeIdentifiers

/// Lets the person share the table as a file. The app itself sends it nowhere.
extension MeasurementExport: Transferable {
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .commaSeparatedText) { export in
            await Data(export.csv.utf8)
        }
        .suggestedFileName("ClimbPulse measurements.csv")
    }
}
