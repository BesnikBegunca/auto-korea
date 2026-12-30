import ActivityKit
import Flutter
import UIKit
import UserNotifications
import WidgetKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let njoftimet = Njoftimet()

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    let ok = super.application(application, didFinishLaunchingWithOptions: launchOptions)
    // Pas super, që prekja e njoftimit të vijë te ne edhe kur aplikacioni ishte i mbyllur
    UNUserNotificationCenter.current().delegate = njoftimet
    if #available(iOS 16.2, *) { KartaKycur.degjo() }
    return ok
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    njoftimet.lidhu(engineBridge.applicationRegistrar.messenger())
  }

  override func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
    super.application(application, didRegisterForRemoteNotificationsWithDeviceToken: deviceToken)
    njoftimet.tokeni(deviceToken.map { String(format: "%02x", $0) }.joined())
  }

  override func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
    super.application(application, didFailToRegisterForRemoteNotificationsWithError: error)
    NSLog("Njoftimet: %@", error.localizedDescription)
  }
}

final class Njoftimet: NSObject, UNUserNotificationCenterDelegate {
  private var kanali: FlutterMethodChannel?
  private var token: String?
  private var prekja: [String: Any]?

  func lidhu(_ m: FlutterBinaryMessenger) {
    let k = FlutterMethodChannel(name: "autokorea/njoftimet", binaryMessenger: m)
    kanali = k
    k.setMethodCallHandler { [weak self] thirrja, pergjigja in
      let qendra = UNUserNotificationCenter.current()
      switch thirrja.method {
      case "gjendja":
        qendra.getNotificationSettings { s in
          DispatchQueue.main.async {
            switch s.authorizationStatus {
            case .notDetermined: pergjigja("papyetur")
            case .denied: pergjigja("ndaluar")
            default:
              UIApplication.shared.registerForRemoteNotifications()
              pergjigja("lejuar")
            }
          }
        }
      case "lejo":
        qendra.requestAuthorization(options: [.alert, .sound]) { po, _ in
          DispatchQueue.main.async {
            if po { UIApplication.shared.registerForRemoteNotifications() }
            pergjigja(po ? "lejuar" : "ndaluar")
          }
        }
      case "token": pergjigja(self?.token)
      case "prekja":
        pergjigja(self?.prekja)
        self?.prekja = nil
      case "cilesimet":
        var adresa = UIApplication.openSettingsURLString
        if #available(iOS 16.0, *) { adresa = UIApplication.openNotificationSettingsURLString }
        if let u = URL(string: adresa) { UIApplication.shared.open(u) }
        pergjigja(nil)
      case "porosia":
        let p = (thirrja.arguments as? String).flatMap { try? JSONDecoder().decode(Porosia.self, from: Data($0.utf8)) }
        Depo.shkruaj(p)
        WidgetCenter.shared.reloadAllTimelines()
        if #available(iOS 16.2, *) { KartaKycur.ndrysho(p) }
        pergjigja(nil)
      default: pergjigja(FlutterMethodNotImplemented)
      }
    }
  }

  func tokeni(_ t: String) {
    token = t
    kanali?.invokeMethod("token", arguments: t)
  }

  func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification, withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
    if #available(iOS 14.0, *) { completionHandler([.banner, .list, .sound]) } else { completionHandler([.alert, .sound]) }
  }

  func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse, withCompletionHandler completionHandler: @escaping () -> Void) {
    let info = response.notification.request.content.userInfo
    var d: [String: Any] = ["lloji": info["lloji"] as? String ?? ""]
    if let id = info["id"] as? Int { d["id"] = id }
    // Dart e merr me "prekja"; nëse ende s'është ndezur, e pret këtu
    prekja = d
    kanali?.invokeMethod("prekje", arguments: nil)
    completionHandler()
  }
}

/// Adresat e kartës shkojnë te serveri, që ajo të lëvizë edhe me aplikacionin e mbyllur.
enum Serveri {
  static func dergo(_ t: [String: String]) async {
    guard let u = URL(string: "https://auto-korea-production.up.railway.app/api/porosia/karta"), let b = try? JSONSerialization.data(withJSONObject: t) else { return }
    var r = URLRequest(url: u)
    r.httpMethod = "POST"
    r.httpBody = b
    r.setValue("application/json", forHTTPHeaderField: "Content-Type")
    r.setValue("application/json", forHTTPHeaderField: "Accept")
    _ = try? await URLSession.shared.data(for: r)
  }
}

/// Karta e madhe në ekranin e kyçur dhe Dynamic Island. iOS e mban deri 12 orë, prandaj hapet prapë kur hapet
/// aplikacioni ose, nga iOS 17.2, kur serveri njofton hapin e ri.
@available(iOS 16.2, *)
enum KartaKycur {
  private static var ndiqen = Set<String>()
  private static let d = UserDefaults.standard

  static func degjo() {
    for a in Activity<PorosiaAttributes>.activities { ndiq(a) }
    Task { for await a in Activity<PorosiaAttributes>.activityUpdates { ndiq(a) } }
    if #available(iOS 17.2, *) {
      Task {
        for await t in Activity<PorosiaAttributes>.pushToStartTokenUpdates {
          d.set(hex(t), forKey: "fillimi")
          await fillimi(Depo.lexo()?.kodi)
        }
      }
    }
  }

  private static func hex(_ t: Data) -> String { t.map { String(format: "%02x", $0) }.joined() }

  /// Me këtë adresë serveri e hap kartën prapë; pa kod, serveri e harron.
  private static func fillimi(_ kodi: String?) async {
    guard let f = d.string(forKey: "fillimi") else { return }
    await Serveri.dergo(["token": f, "lloji": "fillimi", "kodi": kodi ?? ""])
  }

  private static func ndiq(_ a: Activity<PorosiaAttributes>) {
    DispatchQueue.main.async {
      guard ndiqen.insert(a.id).inserted else { return }
      Task { for await t in a.pushTokenUpdates { await Serveri.dergo(["token": hex(t), "lloji": "karta", "kodi": a.attributes.kodi]) } }
    }
  }

  static func ndrysho(_ p: Porosia?) {
    Task { await fillimi(p?.kodi) }
    let l = Activity<PorosiaAttributes>.activities
    for a in l where p == nil || a.attributes.kodi != p?.kodi { Task { await a.end(nil, dismissalPolicy: .immediate) } }
    guard let p else { return }
    let neser = Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: Date()))
    let gj = ActivityContent(state: PorosiaAttributes.ContentState(hapi: p.hapi, arrin: p.arrin ?? ""), staleDate: neser)
    if let a = l.first(where: { $0.attributes.kodi == p.kodi && ($0.activityState == .active || $0.activityState == .stale) }) {
      Task { p.hapi >= 4 ? await a.end(gj, dismissalPolicy: .default) : await a.update(gj) }
      return
    }
    // Nëse klienti e hoqi vetë, nuk ia kthejmë të njëjtën ditë pa ndonjë ndryshim
    let shenja = "\(p.kodi)-\(p.hapi)"
    if d.string(forKey: "karta") == shenja, Date().timeIntervalSince1970 - d.double(forKey: "karta_koha") < 14 * 3600 { return }
    guard ActivityAuthorizationInfo().areActivitiesEnabled, p.hapi < 4 else { return }
    do {
      let a = try Activity.request(attributes: PorosiaAttributes(kodi: p.kodi, vetura: p.vetura), content: gj, pushType: .token)
      ndiq(a)
      d.set(shenja, forKey: "karta")
      d.set(Date().timeIntervalSince1970, forKey: "karta_koha")
    } catch {
      NSLog("Karta: %@", error.localizedDescription)
    }
  }
}
