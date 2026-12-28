import ActivityKit
import Foundation

/// Karta e porosisë në ekranin e kyçur dhe te Dynamic Island.
@available(iOS 16.2, *)
struct PorosiaAttributes: ActivityAttributes {
  struct ContentState: Codable, Hashable {
    var hapi: Int
    var arrin: Date?
  }

  var kodi: String
  var vetura: String
}
