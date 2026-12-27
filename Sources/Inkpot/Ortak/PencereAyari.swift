#if os(macOS)
import AppKit
import SwiftUI

/// Ana pencereye boş, saydam bir birleşik araç çubuğu ekler. Böylece başlık alanı yükselir ve
/// trafik ışıkları cam kenar çubuğunun içine, tuvaldeki gibi üst-sol köşeden içeri oturur.
/// Başlık ve araç çubuğu arka planı görünmez; içerik pencerenin tepesine uzanır.
///
/// Tam ekranda araç çubuğu gizlenir (`tamEkranaGeciyor`/`tamEkrandanCikti`): macOS tam ekranda
/// araç çubuğunu pencereden ayırıp saydam olmayan ayrı bir şerit olarak sürekli gösterir. İçerik
/// güvenli alanı yok saydığı için bu boş şerit başlığı ve kenar çubuğunun tepesini örtüyordu.
/// Tam ekranda trafik ışıkları yoktur; araç çubuğunun tek işi olan konumlama gereksizdir.
struct PencereAyari: NSViewRepresentable {
    /// Hep koyu tema (Akşam): pencere sistem açıkken de koyudur (cam, menü, açılan pencereler); yoksa sistemi izler.
    var koyu = false

    func makeNSView(context: Context) -> Gorunum {
        let g = Gorunum()
        g.koyu = koyu
        return g
    }

    func updateNSView(_ nsView: Gorunum, context: Context) {
        nsView.koyu = koyu
        nsView.uygula()
    }

    final class Gorunum: NSView {
        var koyu = false

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            uygula()
        }

        func uygula() {
            guard let pencere = window else { return }
            if pencere.toolbar == nil {
                pencere.toolbar = NSToolbar(identifier: PencereAyari.aracCubuguKimligi)
            }
            pencere.toolbarStyle = .unified
            pencere.titleVisibility = .hidden
            pencere.titlebarAppearsTransparent = true
            pencere.styleMask.insert(.fullSizeContentView)
            pencere.koyuluk(koyu)
            pencere.toolbar?.isVisible = !pencere.styleMask.contains(.fullScreen)
        }
    }

    static let aracCubuguKimligi = "app.inkpot.ana"

    /// Tam ekran geçişi başlarken (stil maskesinde henüz `.fullScreen` yokken) araç çubuğunu gizler.
    @MainActor static func tamEkranaGeciyor(_ bildirim: Notification) {
        guard let pencere = bildirim.object as? NSWindow,
              pencere.toolbar?.identifier == aracCubuguKimligi else { return }
        pencere.toolbar?.isVisible = false
    }

    /// Tam ekrandan çıkınca araç çubuğunu geri getirir (trafik ışıkları yine kenar çubuğunun içinde).
    @MainActor static func tamEkrandanCikti(_ bildirim: Notification) {
        guard let pencere = bildirim.object as? NSWindow,
              pencere.toolbar?.identifier == aracCubuguKimligi else { return }
        pencere.toolbar?.isVisible = true
    }
}

/// Yalnız pencerenin koyuluğu (Ayarlar penceresi): `koyu` ise hep koyu, değilse sistemi izler.
struct PencereKoyulugu: NSViewRepresentable {
    let koyu: Bool

    func makeNSView(context: Context) -> Gorunum { Gorunum(koyu: koyu) }

    func updateNSView(_ nsView: Gorunum, context: Context) {
        guard nsView.koyu != koyu else { return }
        nsView.koyu = koyu
        // SwiftUI bu turda kendi görünümünü yazar; son söz bizde kalsın.
        DispatchQueue.main.async { nsView.window?.koyuluk(nsView.koyu) }
    }

    final class Gorunum: NSView {
        var koyu: Bool

        init(koyu: Bool) {
            self.koyu = koyu
            super.init(frame: .zero)
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { fatalError() }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            window?.koyuluk(koyu)
        }
    }
}

private extension NSWindow {
    func koyuluk(_ koyu: Bool) {
        let ad = koyu ? NSAppearance.Name.darkAqua : nil
        if appearance?.name != ad { appearance = ad.flatMap { NSAppearance(named: $0) } }
    }
}
#endif
