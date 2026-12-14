import SwiftUI
import UIKit

// Cores do app. Cada cor tem uma versão para o modo claro e outra para o modo escuro.
// Para trocar a paleta, mude só os números hexadecimais (0xRRGGBB) abaixo.
enum Tema {
    // Fundo das telas. No modo escuro é um quase-preto levemente azulado
    // (como no modelo de referência), em vez do preto puro.
    static let fundo = Color(claro: 0xFFFFFF, escuro: 0x0F0F11)
    // Fundo das listas no estilo dos Ajustes do iPhone: cinza bem claro no modo claro (para os
    // cartões brancos aparecerem) e preto no escuro.
    static let fundoAgrupado = Color(claro: 0xF2F2F7, escuro: 0x0F0F11)
    // Botões principais: marrom nos dois modos (no escuro, um tom mais claro).
    static let principal = Color(claro: 0x774D25, escuro: 0x83411D)
    // Letra dos botões principais (branca nos dois modos).
    static let textoNoBotao = Color(claro: 0xFFFFFF, escuro: 0xFFFFFF)
    // Etiquetas (tags) de área de atuação: marrom nos dois modos (no escuro, fundo marrom com letra clara).
    static let etiquetaFundo = Color(claro: 0x774D25, escuro: 0x83411D)
    static let etiquetaTexto = Color(claro: 0xFFFFFF, escuro: 0xFFFFFF)
    // Fundo cheio marrom (área escolhida na edição), com a mesma letra dos botões.
    static let destaqueCheio = Color(claro: 0x774D25, escuro: 0x83411D)
    // Textos de apoio (antes eram o cinza do sistema, que no escuro ficava apagado).
    static let textoSecundario = Color(claro: 0x6C6C70, escuro: 0xAEAEB2)
    // Links, aba selecionada, toggle e dia escolhido no calendário.
    static let destaque = Color(claro: 0x48484A, escuro: 0xC7C7CC)
    // Cartões e quadrados (avatar). No modo escuro ficam mais claros que o fundo.
    static let superficie = Color(claro: 0xFFFFFF, escuro: 0x1C1C1F)
    // Contorno fino dos cartões (some no modo claro, aparece no escuro).
    static let borda = Color(claro: 0xFFFFFF, escuro: 0x2C2C30)
    // Verde da paleta: "Disponível" e confirmação.
    static let sucesso = Color(claro: 0x4E7060, escuro: 0x7FB59B)
    // Grossura da letra de todo o app. Opções: .regular (fina), .medium, .semibold, .bold.
    static let pesoDaLetra: Font.Weight = .medium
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
    // Aplica a cor de destaque e a grossura da letra do app.
    // Fundo marrom escuro no modo escuro (no claro continua branco).
    func fundoPonte() -> some View {
        background(Tema.fundo.ignoresSafeArea())
    }

    func temaPonte() -> some View {
        tint(Tema.destaque)
            .fontWeight(Tema.pesoDaLetra)
    }
}
