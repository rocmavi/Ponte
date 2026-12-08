import SwiftUI
import UIKit

// Cores do app. Cada cor tem uma versão para o modo claro e outra para o modo escuro.
// Para trocar a paleta, mude só os números hexadecimais (0xRRGGBB) abaixo.
enum Tema {
    // Botões principais.
    static let principal = Color(claro: 0x5E3834, escuro: 0x9A5F57)
    // Links, aba selecionada, toggle e dia escolhido no calendário.
    static let destaque = Color(claro: 0x7D4B45, escuro: 0xD8A79F)
    // Cartões e quadrados (avatar). No modo escuro ficam mais claros que o fundo.
    static let superficie = Color(claro: 0xFFFFFF, escuro: 0x2A2120)
    // Contorno fino dos cartões (some no modo claro, aparece no escuro).
    static let borda = Color(claro: 0xFFFFFF, escuro: 0x453836)
    // Verde da paleta: "Disponível" e confirmação.
    static let sucesso = Color(claro: 0x4E7060, escuro: 0x9CC4B1)
}

extension Color {
    init(claro: UInt32, escuro: UInt32) {
        self.init(UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? escuro : claro)
        })
    }
}

private extension UIColor {
    convenience init(hex: UInt32) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255,
                  green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255,
                  alpha: 1)
    }
}

extension View {
    // Aplica a cor de destaque do app (links, abas, toggles, calendário).
    func temaPonte() -> some View {
        tint(Tema.destaque)
    }
}
