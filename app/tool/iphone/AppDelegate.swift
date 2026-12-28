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

/// Karta e madhe në ekranin e kyçur. iOS e mban deri 12 orë, prandaj kthehet kur hapet aplikacioni ose lëviz porosia.
@available(iOS 16.2, *)
enum KartaKycur {
  static func ndrysho(_ p: Porosia?) {
    let l = Activity<PorosiaAttributes>.activities
    for a in l where p == nil || a.attributes.kodi != p?.kodi { Task { await a.end(nil, dismissalPolicy: .immediate) } }
    guard let p else { return }
    let neser = Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: Date()))
    let gj = ActivityContent(state: PorosiaAttributes.ContentState(hapi: p.hapi, arrin: Porosia.data(p.arrin)), staleDate: neser)
    if let a = l.first(where: { $0.attributes.kodi == p.kodi && ($0.activityState == .active || $0.activityState == .stale) }) {
      Task { p.hapi >= 4 ? await a.end(gj, dismissalPolicy: .default) : await a.update(gj) }
      return
    }
    // Nëse klienti e hoqi vetë, nuk ia kthejmë të njëjtën ditë pa ndonjë ndryshim
    let d = UserDefaults.standard, shenja = "\(p.kodi)-\(p.hapi)"
    if d.string(forKey: "karta") == shenja, Date().timeIntervalSince1970 - d.double(forKey: "karta_koha") < 14 * 3600 { return }
    guard ActivityAuthorizationInfo().areActivitiesEnabled, p.hapi < 4 else { return }
    do {
      _ = try Activity.request(attributes: PorosiaAttributes(kodi: p.kodi, vetura: p.vetura), content: gj, pushType: nil)
      d.set(shenja, forKey: "karta")
      d.set(Date().timeIntervalSince1970, forKey: "karta_koha")
    } catch {
      NSLog("Karta: %@", error.localizedDescription)
    }
  }
}
