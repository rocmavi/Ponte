import SwiftUI
import UIKit

// Cores do app. Cada cor tem uma versão para o modo claro e outra para o modo escuro.
// Para trocar a paleta, mude só os números hexadecimais (0xRRGGBB) abaixo.
enum Tema {
    // Fundo das telas. No modo escuro é um marrom bem escuro (combina com os cartões),
    // em vez do preto puro do sistema.
    static let fundo = Color(claro: 0xFFFFFF, escuro: 0x000000)
    // Fundo das listas no estilo dos Ajustes do iPhone: cinza bem claro no modo claro (para os
    // cartões brancos aparecerem) e preto no escuro.
    static let fundoAgrupado = Color(claro: 0xF2F2F7, escuro: 0x000000)
    // Botões principais. No escuro ficam mais claros, com letra escura (mais contraste).
    static let principal = Color(claro: 0x5E3834, escuro: 0x5E3834)
    // Letra dos botões principais.
    static let textoNoBotao = Color(claro: 0xFFFFFF, escuro: 0xFFFFFF)
    // Textos de apoio (antes eram o cinza do sistema, que no escuro ficava apagado).
    static let textoSecundario = Color(claro: 0x6E625F, escuro: 0x98989D)
    // Links, aba selecionada, toggle e dia escolhido no calendário.
    static let destaque = Color(claro: 0x7D4B45, escuro: 0x7D4B45)
    // Cartões e quadrados (avatar). No modo escuro ficam mais claros que o fundo.
    static let superficie = Color(claro: 0xFFFFFF, escuro: 0x3A2724)
    // Contorno fino dos cartões (some no modo claro, aparece no escuro).
    static let borda = Color(claro: 0xFFFFFF, escuro: 0x3A2724)
    // Verde da paleta: "Disponível" e confirmação.
    static let sucesso = Color(claro: 0x4E7060, escuro: 0x4E7060)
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
