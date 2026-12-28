import SwiftUI

enum Ng {
  static let ink = Color(red: 21 / 255, green: 22 / 255, blue: 25 / 255)
  static let amber = Color(red: 1, green: 181 / 255, blue: 71 / 255)
  static let hiri = Color(red: 201 / 255, green: 204 / 255, blue: 211 / 255)
  static let vija = Color(red: 58 / 255, green: 61 / 255, blue: 68 / 255)
  static let pika = Color(red: 86 / 255, green: 90 / 255, blue: 99 / 255)
}

extension Font {
  static func fig(_ m: CGFloat, _ w: Int = 400) -> Font { .custom("Figtree-\(w)", fixedSize: m) }
  static func arch(_ m: CGFloat) -> Font { .custom("Archivo-700", fixedSize: m) }
  static func logo(_ m: CGFloat) -> Font { .custom("ArchivoLogo-800", fixedSize: m) }
}

func diteTekst(_ d: Int) -> String { d == 1 ? "1 ditë" : "\(d) ditë" }

/// Vija Korea – Prishtinë me ikonën aty ku është vetura.
struct Rruga: View {
  let hapi: Int
  var m: CGFloat = 32
  var ngjyra = Ng.amber
  var sfondi = Ng.vija
  var ikona = Ng.ink

  var body: some View {
    GeometryReader { g in
      let t = CGFloat(Porosia.rruga(hapi)), w = g.size.width, x = m / 2 + (w - m) * t, y = g.size.height / 2, p = m * 0.31
      ZStack(alignment: .topLeading) {
        Capsule().fill(sfondi).frame(width: w - p, height: m * 0.16).position(x: w / 2, y: y)
        Capsule().fill(ngjyra).frame(width: max(x, 1), height: m * 0.16).position(x: x / 2, y: y)
        Circle().fill(ngjyra).frame(width: p, height: p).position(x: p / 2, y: y)
        if hapi < 4 { Circle().fill(sfondi == Ng.vija ? Ng.pika : sfondi).frame(width: p, height: p).position(x: w - p / 2, y: y) }
        Circle().fill(ngjyra).frame(width: m, height: m).position(x: x, y: y)
        Image(systemName: Porosia.ikona(hapi)).font(.system(size: m * 0.48, weight: .bold)).foregroundColor(ikona).position(x: x, y: y)
      }
    }
    .frame(height: m)
    .accessibilityHidden(true)
  }
}

/// Karta e plotë: ekrani i kyçur dhe widget-i i mesëm.
struct KartaPorosise: View {
  let vetura: String
  let hapi: Int
  let dite: Int?

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      HStack(alignment: .firstTextBaseline) {
        Text("AUTO KOREA").font(.logo(14)).foregroundColor(.white)
        Spacer(minLength: 12)
        Text(vetura).font(.fig(14)).foregroundColor(Ng.hiri).lineLimit(1)
      }
      Spacer(minLength: 8)
      HStack(alignment: .bottom) {
        Text(Porosia.titulli(hapi)).font(.fig(20, 700)).foregroundColor(.white).lineLimit(1).minimumScaleFactor(0.7)
        Spacer(minLength: 12)
        if let dite {
          VStack(alignment: .trailing, spacing: 0) {
            Text(diteTekst(dite)).font(.arch(26)).foregroundColor(Ng.amber)
            Text("deri në Prishtinë").font(.fig(13)).foregroundColor(Ng.hiri)
          }
        }
      }
      Spacer(minLength: 8)
      Rruga(hapi: hapi, m: 30)
      HStack {
        Text("Korea")
        Spacer()
        Text("Prishtinë")
      }
      .font(.fig(13)).foregroundColor(Ng.hiri).padding(.top, 4)
    }
    .accessibilityElement(children: .combine)
  }
}

/// Widget-i i vogël i ekranit kryesor.
struct KartaVogel: View {
  let hapi: Int
  let dite: Int?

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      Text("AUTO KOREA").font(.logo(12)).foregroundColor(.white)
      Spacer(minLength: 4)
      if let dite {
        Text("\(dite)").font(.arch(46)).foregroundColor(Ng.amber).lineLimit(1).minimumScaleFactor(0.6)
        Text("ditë deri në Prishtinë").font(.fig(12)).foregroundColor(Ng.hiri).lineLimit(1).minimumScaleFactor(0.8)
      }
      Text(Porosia.titulli(hapi)).font(.fig(dite == nil ? 20 : 15, 700)).foregroundColor(.white).lineLimit(2).minimumScaleFactor(0.8).padding(.top, 4)
      Spacer(minLength: 6)
      Rruga(hapi: hapi, m: 22)
    }
    .accessibilityElement(children: .combine)
  }
}

/// Kur klienti ende s'e ka shkruar kodin.
struct PaPorosi: View {
  var body: some View {
    VStack(alignment: .leading, spacing: 6) {
      Text("AUTO KOREA").font(.logo(12)).foregroundColor(.white)
      Spacer(minLength: 4)
      Text("Shkruani kodin e porosisë te aplikacioni").font(.fig(15, 600)).foregroundColor(.white)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
  }
}

/// Nën orë, në ekranin e kyçur. iOS e ngjyros vetë me një ngjyrë.
struct KycurGjere: View {
  let hapi: Int
  let dite: Int?

  var body: some View {
    VStack(alignment: .leading, spacing: 3) {
      HStack(alignment: .firstTextBaseline) {
        Text(Porosia.titulli(hapi)).font(.fig(15, 700)).lineLimit(1).minimumScaleFactor(0.7)
        Spacer(minLength: 6)
        if let dite { Text(diteTekst(dite)).font(.arch(15)) }
      }
      RrugaKycur(hapi: hapi)
      HStack {
        Text("Korea")
        Spacer()
        Text("Prishtinë")
      }
      .font(.fig(12, 600)).opacity(0.8)
    }
    .accessibilityElement(children: .combine)
  }
}

/// Vetëm vija dhe pika, sepse ekrani i kyçur ka një ngjyrë të vetme.
struct RrugaKycur: View {
  let hapi: Int
  var body: some View {
    GeometryReader { g in
      let w = g.size.width, x = 7 + (w - 14) * CGFloat(Porosia.rruga(hapi)), y = g.size.height / 2
      ZStack(alignment: .topLeading) {
        Capsule().opacity(0.3).frame(width: w, height: 4).position(x: w / 2, y: y)
        Capsule().frame(width: x, height: 4).position(x: x / 2, y: y)
        Circle().frame(width: 14, height: 14).position(x: x, y: y)
      }
    }
    .frame(height: 14)
    .accessibilityHidden(true)
  }
}
