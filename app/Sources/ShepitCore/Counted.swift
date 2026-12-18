import Foundation

/// A count and its noun in the interface language: `counted(n, one: "1 meeting", other: "\(n) meetings")`. English
/// keeps a string for one and one for the rest; the Ukrainian of the second has the plural forms in the catalog
/// (interface language design §5.3). A count inside a sentence is a string of the whole sentence, never this.
public func counted(_ count: Int, one: String.LocalizationValue, other: String.LocalizationValue) -> String {
    String(localized: count == 1 ? one : other)
}
