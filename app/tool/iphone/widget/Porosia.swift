import Foundation
import Security

/// Porosia që e ndjek klienti. Aplikacioni e ruan te zinxhiri i përbashkët; widget-i e lexon dhe e rifreskon vetë.
struct Porosia: Codable, Hashable {
  var kodi: String
  var vetura: String
  var hapi: Int
  var arrin: String?

  static let shembull = Porosia(kodi: "", vetura: "Porsche Macan 3.0 GTS", hapi: 2, arrin: nil)

  /// Teksti i shkurtër për çdo hap.
  static func titulli(_ h: Int) -> String {
    let l = ["Kontrata gati", "U nis nga Korea", "Në det", "Te dogana", "Gati në Prishtinë"]
    return l[min(max(h, 0), l.count - 1)]
  }

  static func ikona(_ h: Int) -> String {
    let l = ["doc.text.fill", "shippingbox.fill", "ferry.fill", "building.columns.fill", "checkmark"]
    return l[min(max(h, 0), l.count - 1)]
  }

  /// Sa e ka bërë rrugën, 0 (Korea) deri 1 (Prishtina).
  static func rruga(_ h: Int) -> Double { [0.06, 0.16, 0.45, 0.8, 1][min(max(h, 0), 4)] }

  static func data(_ s: String?) -> Date? {
    guard let s, !s.isEmpty else { return nil }
    let f = DateFormatter()
    f.calendar = Calendar(identifier: .gregorian)
    f.locale = Locale(identifier: "en_US_POSIX")
    f.dateFormat = "yyyy-MM-dd"
    return f.date(from: s)
  }

  /// Ditët deri te arritja; nil kur s'ka datë, ka kaluar ose vetura ka arritur.
  static func dite(_ arrin: Date?, hapi: Int, nga: Date) -> Int? {
    guard let arrin, hapi < 4 else { return nil }
    let k = Calendar.current
    let d = k.dateComponents([.day], from: k.startOfDay(for: nga), to: k.startOfDay(for: arrin)).day ?? 0
    return d > 0 ? d : nil
  }

  func dite(nga: Date) -> Int? { Porosia.dite(Porosia.data(arrin), hapi: hapi, nga: nga) }
}

/// Ruajtja e përbashkët mes aplikacionit dhe widget-it.
enum Depo {
  private static let kerkesa: [String: Any] = [
    kSecClass as String: kSecClassGenericPassword,
    kSecAttrService as String: "autokorea.porosia",
    kSecAttrAccount as String: "porosia",
    kSecAttrAccessGroup as String: "BZLY382S54.com.besnikbegunca.autokorea.shared",
  ]

  static func lexo() -> Porosia? {
    var k = kerkesa
    k[kSecReturnData as String] = true
    var r: CFTypeRef?
    guard SecItemCopyMatching(k as CFDictionary, &r) == errSecSuccess, let d = r as? Data else { return nil }
    return try? JSONDecoder().decode(Porosia.self, from: d)
  }

  @discardableResult
  static func shkruaj(_ p: Porosia?) -> Bool {
    SecItemDelete(kerkesa as CFDictionary)
    guard let p, let d = try? JSONEncoder().encode(p) else { return p == nil }
    var k = kerkesa
    k[kSecValueData as String] = d
    // Lexohet edhe kur telefoni është i kyçur
    k[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
    return SecItemAdd(k as CFDictionary, nil) == errSecSuccess
  }
}
