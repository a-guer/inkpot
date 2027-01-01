import Foundation

/// İlk dolu satır; uzunsa sözcük sınırında kısaltılıp "…" eklenir.
public func metinBasligi(_ ham: String, enFazla: Int = 60) -> String {
    let ilk = ham.split(whereSeparator: \.isNewline)
        .lazy
        .map { $0.trimmingCharacters(in: .whitespaces) }
        .first { !$0.isEmpty } ?? ""
    guard ilk.count > enFazla else { return ilk }
    let kesik = ilk.prefix(enFazla)
    if let bosluk = kesik.lastIndex(of: " "), kesik.distance(from: kesik.startIndex, to: bosluk) >= enFazla / 2 {
        return String(kesik[..<bosluk]).trimmingCharacters(in: .punctuationCharacters.union(.whitespaces)) + "…"
    }
    return String(kesik) + "…"
}
