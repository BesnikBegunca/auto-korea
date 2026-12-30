import ActivityKit
import SwiftUI
import WidgetKit

@main
struct AutoKoreaWidgets: WidgetBundle {
  var body: some Widget {
    PorosiaWidget()
    PorosiaLive()
  }
}

struct Hyrja: TimelineEntry {
  let date: Date
  let porosia: Porosia?
}

struct Furnizuesi: TimelineProvider {
  static let serveri = Bundle.main.object(forInfoDictionaryKey: "Serveri") as? String ?? ""

  func placeholder(in context: Context) -> Hyrja { shembull() }

  func getSnapshot(in context: Context, completion: @escaping (Hyrja) -> Void) {
    completion(context.isPreview ? Depo.lexo().map { Hyrja(date: Date(), porosia: $0) } ?? shembull() : Hyrja(date: Date(), porosia: Depo.lexo()))
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<Hyrja>) -> Void) {
    guard let p = Depo.lexo() else {
      completion(Timeline(entries: [Hyrja(date: Date(), porosia: nil)], policy: .never)) // aplikacioni e rifreskon kur shtohet kodi
      return
    }
    rifresko(p) { e in
      // Numri i ditëve ndërrohet në mesnatë edhe pa internet
      let tani = Date(), k = Calendar.current
      var l = [Hyrja(date: tani, porosia: e)]
      for i in 1...6 {
        if let d = k.date(byAdding: .day, value: i, to: k.startOfDay(for: tani)) { l.append(Hyrja(date: d, porosia: e)) }
      }
      completion(Timeline(entries: l, policy: .after(tani.addingTimeInterval(3 * 3600))))
    }
  }

  private func shembull() -> Hyrja {
    var p = Porosia.shembull
    let f = DateFormatter()
    f.locale = Locale(identifier: "en_US_POSIX")
    f.dateFormat = "yyyy-MM-dd"
    p.arrin = f.string(from: Date().addingTimeInterval(31 * 86400))
    return Hyrja(date: Date(), porosia: p)
  }

  /// Gjendja e re nga serveri; pa internet mbetet e fundit.
  private func rifresko(_ p: Porosia, _ gati: @escaping (Porosia) -> Void) {
    guard let u = URL(string: Furnizuesi.serveri + "/api/porosia") else { return gati(p) }
    var r = URLRequest(url: u, timeoutInterval: 12)
    r.httpMethod = "POST"
    r.setValue("application/json", forHTTPHeaderField: "Content-Type")
    r.httpBody = try? JSONSerialization.data(withJSONObject: ["kodi": p.kodi])
    URLSession.shared.dataTask(with: r) { d, _, _ in
      guard let d, let j = try? JSONSerialization.jsonObject(with: d) as? [String: Any], let o = j["porosia"] as? [String: Any], let h = o["hapi"] as? Int else { return gati(p) }
      var e = p
      e.hapi = h
      e.arrin = o["arrin"] as? String
      e.vetura = o["vetura"] as? String ?? p.vetura
      // Mos e kthe kodin nëse klienti e hoqi ndërkohë
      if e != p, Depo.lexo()?.kodi == p.kodi { Depo.shkruaj(e) }
      gati(e)
    }.resume()
  }
}

struct PorosiaWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "Porosia", provider: Furnizuesi()) { PorosiaPamja(e: $0) }
      .configurationDisplayName("Porosia ime")
      .description("Ku është vetura dhe sa ditë i duhen deri në Prishtinë.")
      .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryCircular, .accessoryInline])
      .contentMarginsDisabled()
  }
}

struct PorosiaPamja: View {
  @Environment(\.widgetFamily) private var lloji
  let e: Hyrja

  var body: some View {
    let d = e.porosia?.dite(nga: e.date), h = e.porosia?.hapi ?? 0
    switch lloji {
    case .accessoryInline:
      if e.porosia == nil { Text("Auto Korea") } else { Label(d.map { "\(Porosia.titulli(h)), \(diteTekst($0))" } ?? Porosia.titulli(h), systemImage: Porosia.ikona(h)).sfond(nil) }
    case .accessoryCircular:
      Group {
        if e.porosia == nil {
          Image(systemName: "car.fill").font(.system(size: 22))
        } else {
          Gauge(value: Porosia.rruga(h)) {
            Image(systemName: Porosia.ikona(h))
          } currentValueLabel: {
            if let d { Text("\(d)").font(.arch(18)) } else { Image(systemName: Porosia.ikona(h)) }
          }
          .gaugeStyle(.accessoryCircular)
          .accessibilityLabel(d.map { "\(Porosia.titulli(h)), edhe \(diteTekst($0))" } ?? Porosia.titulli(h))
        }
      }.sfond(nil)
    case .accessoryRectangular:
      Group {
        if e.porosia == nil { Text("Shkruani kodin e porosisë te aplikacioni").font(.fig(14, 600)) } else { KycurGjere(hapi: h, dite: d) }
      }.sfond(nil)
    case .systemSmall:
      Group { if e.porosia == nil { PaPorosi() } else { KartaVogel(hapi: h, dite: d) } }.padding(16).sfond(Ng.ink)
    default:
      Group { if let p = e.porosia { KartaPorosise(vetura: p.vetura, hapi: h, dite: d) } else { PaPorosi() } }.padding(18).sfond(Ng.ink)
    }
  }
}

extension View {
  @ViewBuilder func sfond(_ c: Color?) -> some View {
    if #available(iOS 17.0, *) {
      containerBackground(for: .widget) { c ?? .clear }
    } else {
      frame(maxWidth: .infinity, maxHeight: .infinity).background(c ?? .clear)
    }
  }
}

struct PorosiaLive: Widget {
  var body: some WidgetConfiguration {
    ActivityConfiguration(for: PorosiaAttributes.self) { c in
      KartaPorosise(vetura: c.attributes.vetura, hapi: c.state.hapi, dite: Porosia.dite(Porosia.data(c.state.arrin), hapi: c.state.hapi, nga: Date()))
        .padding(.horizontal, 20).padding(.vertical, 16)
        .frame(height: 158)
        .activityBackgroundTint(Ng.ink.opacity(0.94))
        .activitySystemActionForegroundColor(.white)
    } dynamicIsland: { c in
      let h = c.state.hapi, d = Porosia.dite(Porosia.data(c.state.arrin), hapi: h, nga: Date())
      return DynamicIsland {
        DynamicIslandExpandedRegion(.leading) {
          Text(Porosia.titulli(h)).font(.fig(17, 700)).lineLimit(1).minimumScaleFactor(0.7).padding(.leading, 6)
        }
        DynamicIslandExpandedRegion(.trailing) {
          if let d { Text(diteTekst(d)).font(.arch(20)).foregroundColor(Ng.amber).padding(.trailing, 6) }
        }
        DynamicIslandExpandedRegion(.bottom) {
          VStack(spacing: 4) {
            Rruga(hapi: h, m: 26)
            HStack { Text("Korea"); Spacer(); Text("Prishtinë") }.font(.fig(13)).foregroundColor(Ng.hiri)
          }.padding(.horizontal, 6)
        }
      } compactLeading: {
        Image(systemName: Porosia.ikona(h)).foregroundColor(Ng.amber)
      } compactTrailing: {
        if let d { Text(diteTekst(d)).font(.fig(14, 700)).foregroundColor(Ng.amber) }
      } minimal: {
        Image(systemName: Porosia.ikona(h)).foregroundColor(Ng.amber)
      }
    }
  }
}
