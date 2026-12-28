import Foundation
import Testing
@testable import InkpotCore

@Suite struct SVGKagidiTests {
    private func svg(_ ic: String, kutu: String = "0 0 512 512") throws -> String {
        try svgTemizle("<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"\(kutu)\">\(ic)</svg>")
    }

    private let daire = "<circle cx=\"256\" cy=\"256\" r=\"200\" fill=\"#C7B8EA\"/>"

    @Test func tamKagitKalkar() throws {
        let kagitlar = [
            "<rect width=\"512\" height=\"512\" fill=\"#F4EFE6\"/>",
            "<rect x=\"0\" y=\"0\" width=\"512\" height=\"512\" fill=\"#f4efe6\"></rect>",
            "<rect width=\"100%\" height=\"100%\" fill=\"#F4EFE6\"/>",
            "<rect x=\"-10\" y=\"-10\" width=\"540\" height=\"540\" fill=\"#F4EFE6\"/>",
        ]
        for k in kagitlar { #expect(svgKagitsiz(try svg(k + daire)) == (try svg(daire))) }
        let genis = "<rect width=\"512\" height=\"384\" fill=\"#F4EFE6\"/>"
        #expect(svgKagitsiz(try svg(genis + daire, kutu: "0 0 512 384")) == (try svg(daire, kutu: "0 0 512 384")))
    }

    @Test func tanimlardanSonrakiKagitKalkar() throws {
        let tanim = "<defs><clipPath id=\"c\"><circle cx=\"256\" cy=\"256\" r=\"200\"/></clipPath></defs>"
        let cizim = "<g clip-path=\"url(#c)\">\(daire)</g>"
        let kagit = "<rect width=\"512\" height=\"512\" fill=\"#F4EFE6\"/>"
        #expect(svgKagitsiz(try svg(tanim + kagit + cizim)) == (try svg(tanim + cizim)))
    }

    /// Kâğıt olmayan dikdörtgene dokunulmaz.
    @Test func cizimParcasiKalir() throws {
        let kalanlar = [
            daire,
            "<rect width=\"512\" height=\"300\" fill=\"#F4EFE6\"/>",
            "<rect x=\"40\" width=\"512\" height=\"512\" fill=\"#F4EFE6\"/>",
            "<rect width=\"512\" height=\"512\" fill=\"#5DA9E9\"/>",
            "<rect width=\"512\" height=\"512\" fill=\"#F4EFE6\" stroke=\"#23302A\"/>",
            "<rect id=\"k\" width=\"512\" height=\"512\" fill=\"#F4EFE6\"/>",
            daire + "<rect width=\"512\" height=\"512\" fill=\"#F4EFE6\"/>",
        ]
        for ic in kalanlar {
            let s = try svg(ic + daire)
            #expect(svgKagitsiz(s) == s)
        }
        #expect(svgKagitsiz("") == "")
        #expect(svgKagitsiz("bozuk <svg") == "bozuk <svg")
    }

    /// Örnek çizimlerin hepsinde tek bir kâğıt vardır, kalkınca geçerli SVG kalır.
    @Test func ornekCizimler() throws {
        let klasor = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent("docs/tasarim/ornek-svg")
        let dosyalar = try FileManager.default.contentsOfDirectory(at: klasor, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "svg" }
        #expect(dosyalar.count > 40)
        for d in dosyalar {
            let temiz = try svgTemizle(String(contentsOf: d, encoding: .utf8))
            let kagitsiz = svgKagitsiz(temiz)
            #expect(kagitsiz.utf8.count < temiz.utf8.count, "\(d.lastPathComponent)")
            #expect(try svgTemizle(kagitsiz) == kagitsiz, "\(d.lastPathComponent)")
        }
    }
}
