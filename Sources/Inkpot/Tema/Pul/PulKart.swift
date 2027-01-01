#if os(macOS)
import InkpotCore
import SwiftUI

/// Pul temasının kelime kartı. Sözleşme: `TemaKabugu.swift` (4. bölüm). Büyük bir pul gibi: üstte kelimenin renginde
/// çerçeveli resim kutusu (IPA köşesinde), altında kelime, anlam, aha, parçalar, eş ve zıtlar. Geniş pencerede duvarın ortasında
/// 402 pt'lik kart; dar pencerede konağın camı içinde resim solda, yazı sağda.
struct PulKart: View {
    let k: KartBaglami

    var body: some View {
        switch k.yer {
        case .yanda: PulYandaKart(k: k)
        case .kipsel: PulKipselKart(k: k)
        }
    }
}

// MARK: - Duvardaki kart

/// En az 476 pt; içerik daha uzunsa duvarın izin verdiği yere dek uzar, sonra kendi içinde kayar.
private struct PulYandaKart: View {
    let k: KartBaglami
    /// İçeriğin ölçülen boyu. Kartın genişliği sabittir: boy içeriği değiştirmez, ölçüm tek adımda oturur.
    @State private var icerik: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    init(k: KartBaglami) { self.k = k }

    private var boy: CGFloat { max(PulOkuDuzeni.kartOlcusu.height, icerik) }

    var body: some View {
        let sekil = RoundedRectangle(cornerRadius: 10, style: .continuous)
        KartKaydirma(k) {
            PulDikIcerik(k: k)
                .onGeometryChange(for: CGFloat.self) { $0.size.height.rounded(.up) } action: { olculdu($0) }
        }
        .frame(maxWidth: PulOkuDuzeni.kartOlcusu.width, maxHeight: boy)
        .background(PulRenk.kart, in: sekil)
        .clipShape(sekil)
        .overlay {
            sekil.strokeBorder(PulRenk.kenar, lineWidth: 1)
                .allowsHitTesting(false)
        }
        // Resim kutusunun sol üst köşesinde (sağında IPA var); içerik kayınca yerinde kalır.
        .overlay(alignment: .topLeading) {
            KartKapatDugmesi(k: k, boyut: 30)
                .padding(.top, 30)
                .padding(.leading, 38)
        }
        // Kartın boş yerine tıklamak altındaki pula geçmesin.
        .contentShape(sekil)
        .background {
            sekil.fill(PulRenk.kart)
                .shadow(color: Color.black.opacity(0.45), radius: 30, y: 26)
        }
    }

    private func olculdu(_ yeni: CGFloat) {
        guard yeni != icerik else { return }
        if icerik == 0 {
            icerik = yeni
        } else {
            withAnimation(Tema.Hareket.uygun(hareketiAzalt)) { icerik = yeni }
        }
    }
}

/// Dik kart: her şey ortalı, alt alta. Taslakta parçaların altında kalan 64 pt'ye kasaba satırı ve düğmeler sığar: kısa
/// açıklamalı kart 476 pt'de kalır, duvarın üst ve alt sırası açık durur.
private struct PulDikIcerik: View {
    let k: KartBaglami

    var body: some View {
        VStack(spacing: 0) {
            if k.resimAlani { PulResimKutusu(k: k, boy: 212, resim: 200) }
            PulKelimeSatiri(k: k)
                .padding(.top, 8)
            PulAnlam(k: k, orta: true)
            PulParcalar(k: k)
                .padding(.top, 14)
            PulCiftler(k: k, orta: true)
                .padding(.top, k.ciftler.isEmpty ? 0 : 14)
            PulBilgiler(k: k, orta: true)
                .padding(.top, 9)
            PulKartAlti(k: k, orta: true)
                .padding(.top, 3)
        }
        // Resim hiç gelmeyecekse kelime kapatma düğmesinin altından başlar.
        .padding(.top, k.resimAlani ? 20 : 58)
        .padding(.horizontal, 28)
        .padding(.bottom, 7)
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Dar pencere

/// Konağın kipsel katmanında yalnız içerik: resim solda, yazı sağda. Sağ üstte konağın kapatma düğmesine yer kalır.
private struct PulKipselKart: View {
    let k: KartBaglami

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 26) {
                if k.resimAlani {
                    PulResimKutusu(k: k, boy: 248, resim: 224)
                        .frame(width: 330)
                }
                VStack(alignment: .leading, spacing: 0) {
                    PulKelimeSatiri(k: k)
                        .padding(.trailing, 44)
                    PulAnlam(k: k, orta: false)
                    PulParcalar(k: k)
                        .padding(.top, 16)
                    PulBilgiler(k: k, orta: false)
                        .padding(.top, 16)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            PulCiftler(k: k, orta: false)
                .padding(.top, k.ciftler.isEmpty ? 0 : 2)
            HStack(alignment: .top, spacing: 12) {
                PulKartAlti(k: k, orta: false)
                Button("Okumaya dön", action: k.kapat)
                    .buttonStyle(.tema(.dolu, yukseklik: 40, yatayPay: 20))
                    .help("Okumaya dön (Esc)")
            }
        }
        .padding(26)
    }
}
#endif
