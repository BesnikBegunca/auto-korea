// Vizaton widget-in në Mac, vetëm për ta parë: swiftc widget/Porosia.swift widget/Pamjet.swift pamje.swift
import AppKit
import CoreText
import SwiftUI

@main
struct Pamje {
  @MainActor static func main() {
    for f in ["Archivo-700", "ArchivoLogo-800", "Figtree-400", "Figtree-600", "Figtree-700"] {
      CTFontManagerRegisterFontsForURL(URL(fileURLWithPath: "fonts/\(f).ttf") as CFURL, .process, nil)
    }
    let ditet: [Int?] = [46, 44, 37, 6, nil]
    let v = HStack(alignment: .top, spacing: 16) {
      ForEach(0..<5) { h in
        VStack(alignment: .leading, spacing: 16) {
          KartaPorosise(vetura: h == 1 ? "Mercedes-Benz E-Class E220d Avantgarde" : "Porsche Macan 3.0 GTS", hapi: h, dite: ditet[h]).padding(18).frame(width: 338, height: 158).background(Ng.ink).cornerRadius(24)
          KartaVogel(hapi: h, dite: ditet[h]).padding(16).frame(width: 158, height: 158).background(Ng.ink).cornerRadius(24)
          KycurGjere(hapi: h, dite: ditet[h]).foregroundColor(.white).frame(width: 160, height: 72)
        }
      }
    }.padding(20).background(Color(white: 0.45))
    // Pa Metal: Mac-ët e GitHub-it s'kanë kartelë grafike
    let h = NSHostingView(rootView: v)
    h.frame = NSRect(origin: .zero, size: h.fittingSize)
    let w = NSWindow(contentRect: h.frame, styleMask: .borderless, backing: .buffered, defer: false)
    w.contentView = h
    h.layoutSubtreeIfNeeded()
    RunLoop.main.run(until: Date().addingTimeInterval(1))
    guard let b = h.bitmapImageRepForCachingDisplay(in: h.bounds) else { exit(1) }
    h.cacheDisplay(in: h.bounds, to: b)
    guard let d = b.representation(using: .png, properties: [:]) else { exit(1) }
    try! d.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
  }
}
