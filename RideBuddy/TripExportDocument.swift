//
//  TripExportDocument.swift
//  Drive With Me!
//
//  Created by Aiden Mathew on 8/6/25.
//


import Foundation
import UniformTypeIdentifiers
import SwiftUI

struct TripExportDocument: FileDocument {
    static var readableContentTypes: [UTType] = [.json]
    static var writableContentTypes: [UTType] = [.json]

    var trips: [Trip]

    init(trips: [Trip]) {
        self.trips = trips
    }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        self.trips = try JSONDecoder().decode([Trip].self, from: data)
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        let data = try JSONEncoder().encode(trips)
        return .init(regularFileWithContents: data)
    }
}