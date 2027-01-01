#if os(macOS)
import InkpotCore
import SwiftUI

/// Ortak kelime kartı (kendi kartını çizmeyen tema bunu kullanır; tuvaldeki `Kart.dc.html`). Solda halka renginde 6 pt
/// halkalı resim; sağda kelime ve yanında "a/an" / "some" / "≠" çipi, altında IPA ve ses düğmesi; anlam, aha ve kasaba
/// satırı. Altta "Nasıl kurulmuş?" ile "Eş ve zıt" panelleri, düğmeler ve "Daha fazla". Dar kartta (yanda ya da dar pencerede) resim üsttedir.
struct StandartKart: View {
    let k: KartBaglami

    var body: some View {
        switch k.yer {
        case .kipsel:
            StandartKartIcerigi(k: k)
        case .yanda:
            let sekil = RoundedRectangle(cornerRadius: Tema.Kose.yuzey, style: .continuous)
            KartKaydirma(k) { StandartKartIcerigi(k: k) }
                .clipShape(sekil)
                .camYuzey(sekil, ton: Tema.Renk.kartCami)
                .overlay(alignment: .topTrailing) {
                    KartKapatDugmesi(k: k, boyut: 34).padding(14)
                }
        }
    }
}

/// Ortak kartın içeriği, zeminsiz ve kaydırmasız.
struct StandartKartIcerigi: View {
    let k: KartBaglami
    @State private var genislik: CGFloat = 0
    @Environment(\.kartOlcu) private var olcu
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    private var yanda: Bool { k.yer == .yanda }
    private var dar: Bool { yanda || (genislik > 0 && genislik < KartOlcu.darGenislik) }

    var body: some View {
        VStack(alignment: .leading, spacing: olcu.bolumAraligi) {
            let ust = dar ? AnyLayout(VStackLayout(alignment: .center, spacing: olcu.ustAralik))
                : AnyLayout(HStackLayout(alignment: .center, spacing: olcu.ustAralik))
            ust {
                if k.resimAlani { KartResmiGorunumu(k: k, boyut: olcu.resim, bicim: KartResimBicimi(halka: olcu.halka)) }
                yaziSutunu
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.trailing, dar ? 0 : 36)   // kapatma düğmesine değmesin

            if !k.tuglalar.isEmpty {
                KartKurulusPaneli(k: k)
                    .transition(.opacity)
            } else if k.hal == .iskelet && k.kurulusBeklenir {
                // Parçalı kelimede panel gelir: iskelet yerini tutar. Kartın üst kenarı bu yükseklikle
                // yerleşir; parça yoksa panel kalkar, kart alttan kısalır, kelime yerinde kalır.
                // Phrasal verb parça almaz: yer tutulmaz (yoksa ölçü seçimi değişip kart yeniden kurulur).
                KartIskeletPaneli()
                    .transition(.opacity)
            }

            if !k.ciftler.isEmpty {
                KartCiftBolumu(k: k)
                    .padding(.vertical, 16)
                    .padding(.horizontal, 20)
                    .background(Tema.Renk.kartYuzeyi, in: RoundedRectangle(cornerRadius: Tema.Kose.kart, style: .continuous))
            }

            dugmeler

            if k.fazla.wrappedValue, let kart = k.kart {
                DahaFazlaBolumu(kart: kart, dar: dar)
                    .kartFazlaBasi()
                    .transition(.opacity.combined(with: .offset(y: hareketiAzalt ? 0 : -6)))
            }
        }
        .padding(olcu.icPay)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { genislik = $0 }
    }

    // MARK: Yazı sütunu

    private var yaziSutunu: some View {
        VStack(alignment: .leading, spacing: 10) {
            baslikSatiri
            if let anlam = k.anlam {
                Text(anlam)
                    .font(Tema.Yazi.arayuz(olcu.anlam, .medium))
                    .foregroundStyle(Tema.Renk.murekkep)
                    .fixedSize(horizontal: false, vertical: true)
                    .transition(.opacity)
            }
            if let kart = k.kart {
                if !kart.aha.isEmpty {
                    KartAha(k: k, boyut: olcu.aha)
                        .lineSpacing(olcu.ahaSatirAraligi)
                        .frame(maxWidth: 440, alignment: .leading)
                        .padding(.top, 6)
                        .transition(.opacity)
                }
                if k.kasaba != nil {
                    KartKasabaSatiri(k: k)
                        .padding(.top, 6)
                        .transition(.opacity)
                }
            } else if k.yukleniyor {
                KartIskeletSatirlari(kasabaSatiri: k.kasabaBeklenir, anlamli: k.anlam != nil)
                    .transition(.opacity)
            } else if k.hal == .hata {
                KartHataGorunumu(k: k)
                    .transition(.opacity)
            }
        }
    }

    /// Kelime ve yanında halka renginin yazılı işareti; altında IPA satırı.
    private var baslikSatiri: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: 14) {
                Text(k.lemma)
                    .font(Tema.Yazi.baslik(olcu.baslik, agirlik: 650))
                    .tracking(-0.015 * olcu.baslik)
                    .foregroundStyle(Tema.Renk.murekkep)
                    .lineLimit(1)
                    .minimumScaleFactor(0.45)
                    .environment(\.locale, ingilizceYerel)
                if k.halka != .notr {
                    HalkaIsareti(halka: k.halka, boyut: olcu.halkaIsareti)
                        .layoutPriority(1)
                        .transition(.opacity)
                }
            }
            // VoiceOver: "hospital, sayılabilir" tek başlık.
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            // Satır her hâlde ses düğmesi kadar yüksektir: IPA gelince hiçbir şey kaymaz.
            HStack(alignment: .center, spacing: 12) {
                KartOkunusu(k: k, boyut: olcu.okunus)
                KartSesDugmesi(k: k)
                    .buttonStyle(CamDaireBicimi())
            }
        }
    }

    // MARK: Düğmeler

    @ViewBuilder
    private var dugmeler: some View {
        if yanda {
            if k.yukleniyor {
                iskeletDugmeler
            } else if k.veriNotu != nil {
                KartVeriNotu(k: k)
            } else if k.dahaFazlaBasligi != nil || k.yenidenCizGorunur {
                SarmaDuzeni(yatay: 6, dikey: 8) {
                    KartDahaFazlaDugmesi(k: k, kisa: "Daha fazla")
                        .buttonStyle(.tema(.cam(), yukseklik: 38, yatayPay: 14, yazi: 13))
                    KartYenidenCizDugmesi(k: k)
                        .buttonStyle(.tema(.sade, yukseklik: 38, yatayPay: 10, yazi: 13))
                    KartNotSatiri(k: k)
                }
            }
        } else {
            HStack(spacing: 10) {
                if k.yukleniyor { iskeletDugmeler }
                KartDahaFazlaDugmesi(k: k)
                    .buttonStyle(.tema(.cam()))
                KartYenidenCizDugmesi(k: k)
                    .buttonStyle(.tema(.sade, yatayPay: 12))
                KartNotSatiri(k: k)
                    .transition(.opacity)
                KartVeriNotu(k: k)
                Spacer(minLength: 8)
                Button("Okumaya dön", action: k.kapat)
                    .buttonStyle(.tema(.dolu, yatayPay: 20))
                    .help("Okumaya dön (Esc)")
            }
        }
    }

    /// Gelecek düğmelerin yeri ("Daha fazla", "Resmi yeniden çiz").
    private var iskeletDugmeler: some View {
        HStack(spacing: 10) {
            Capsule().fill(Tema.Renk.murekkep.opacity(0.07)).frame(maxWidth: 150).frame(height: KartOlcu.dugmeYuksekligi)
            if k.cizilir {
                Capsule().fill(Tema.Renk.murekkep.opacity(0.05)).frame(maxWidth: 150).frame(height: KartOlcu.dugmeYuksekligi)
            }
        }
        .parilti()
        .accessibilityHidden(true)
        .transition(.opacity)
    }
}
#endif
