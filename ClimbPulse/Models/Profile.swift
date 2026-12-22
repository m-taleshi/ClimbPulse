//
//  Profile.swift
//  ClimbPulse
//

/// Where the profile is kept in UserDefaults.
enum ProfileKey {
    static let gender = "profile_gender"
    static let birthDate = "profile_birthdate"
    static let education = "profile_education"
    /// Whole kilograms as text, or empty.
    static let weight = "profile_weight"
    /// Whole centimeters as text, or empty.
    static let height = "profile_height"
}

enum Gender: String, CaseIterable {
    case male, female, unspecified
    
    var label: String {
        switch self {
        case .male: "Man"
        case .female: "Woman"
        case .unspecified: "Prefer not to say"
        }
    }
}

enum Education: String, CaseIterable {
    case basic, highSchool, university, unspecified
    
    var label: String {
        switch self {
        case .basic: "Basic"
        case .highSchool: "High school"
        case .university: "University"
        case .unspecified: "Prefer not to say"
        }
    }
}
