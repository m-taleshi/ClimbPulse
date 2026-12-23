//
//  ProfileView.swift
//  ClimbPulse
//
//  Facts about the person, and about the app.
//

import SwiftUI

struct ProfileView: View {
    private enum Sheet: Identifiable {
        case birthDate, weight, height
        var id: Self { self }
    }
    
    @AppStorage(ProfileKey.gender) private var gender: Gender = .unspecified
    /// Seconds since 1970. Nil until the person picks a month.
    @AppStorage(ProfileKey.birthDate) private var birthDate: Double?
    @AppStorage(ProfileKey.education) private var education: Education = .unspecified
    @AppStorage(ProfileKey.weight) private var weight = ""
    @AppStorage(ProfileKey.height) private var height = ""
    
    @State private var sheet: Sheet?
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Basic Info") {
                    Picker("Legal gender", selection: $gender) {
                        ForEach(Gender.allCases, id: \.self) { Text($0.label).tag($0) }
                    }
                    ValueRow(title: "Birth month & year", value: birthMonth) { sheet = .birthDate }
                    Picker("Education", selection: $education) {
                        ForEach(Education.allCases, id: \.self) { Text($0.label).tag($0) }
                    }
                }
                .listRowBackground(Color.raised)
                
                Section {
                    ValueRow(title: "Weight", value: weight.isEmpty ? nil : "\(weight) kg") { sheet = .weight }
                    ValueRow(title: "Height", value: height.isEmpty ? nil : "\(height) cm") { sheet = .height }
                } header: {
                    Text("Body")
                } footer: {
                    Text("""
                        Your birth month is used to estimate how hard an activity was for your heart, and your weight for \
                        the climbing power on stairs. Everything here is optional and stays on this iPhone. Only your \
                        weight is also in the CSV file, if you export one.
                        """)
                }
                .listRowBackground(Color.raised)
                
                Section("ClimbPulse") {
                    NavigationLink("How It Works") { HowItWorksView() }
                    WebLink(title: "Website", destination: AppLink.website)
                    WebLink(title: "Source Code", destination: AppLink.sourceCode)
                    LabeledContent("Version", value: Bundle.main.shortVersion)
                }
                .listRowBackground(Color.raised)
            }
            .foregroundStyle(Color.ink)
            .scrollContentBackground(.hidden)
            .readableRows()
            .pageBackground()
            .pageTitle("Profile")
            .sheet(item: $sheet) { sheet in
                Group {
                    switch sheet {
                    case .birthDate: BirthMonthSheet(birthDate: $birthDate)
                    case .weight: NumberSheet(title: "Weight", unit: "kg", range: 40...180, start: 65, value: $weight)
                    case .height: NumberSheet(title: "Height", unit: "cm", range: 140...220, start: 170, value: $height)
                    }
                }
                .presentationDetents([.medium])
            }
        }
    }
    
    private var birthMonth: String? {
        birthDate.map { Date(timeIntervalSince1970: $0).formatted(.dateTime.month(.abbreviated).year()) }
    }
}

enum AppLink {
    static let website = URL(string: "https://m-taleshi.github.io/ClimbPulse/")!
    static let sourceCode = URL(string: "https://github.com/m-taleshi/ClimbPulse")!
    static let stairTestMethod = URL(string: "https://github.com/m-taleshi/smartphone-ppg-stair-test")!
    /// The project page of the original app, in Finnish.
    static let originalApp = URL(string: "https://www.jyu.fi/fi/hankkeet/porrastesti")!
}

private extension Bundle {
    var shortVersion: String {
        object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }
}

/// A row that leaves the app.
private struct WebLink: View {
    let title: String
    let destination: URL
    
    var body: some View {
        Link(destination: destination) {
            HStack {
                Text(title)
                Spacer()
                Image(systemName: "arrow.up.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.inkSoft)
                    .accessibilityHidden(true)
            }
        }
    }
}

/// A row that opens a sheet to change its value.
private struct ValueRow: View {
    let title: String
    let value: String?
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            LabeledContent(title) {
                Text(value ?? "Not set").foregroundStyle(Color.inkSoft)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}
