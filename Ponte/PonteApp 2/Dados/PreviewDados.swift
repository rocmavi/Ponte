import SwiftUI

// Dados de exemplo usados pelos #Preview de cada tela (painel Canvas do Xcode).
// Nada daqui é salvo no aparelho: usa AppStore(emMemoria: true).
enum PreviewDados {
    static let contratante = Usuario(papel: .contratante, nome: "Maria Souza",
                                     email: "maria@exemplo.com",
                                     senhaHash: AppStore.gerarHash("123456"),
                                     telefone: "(00) 90000-0000", cidade: "Sua cidade",
                                     organizacao: "Aurora Eventos", tipoContratante: "Empresa")

    static let interprete = Usuario(papel: .interprete, nome: "Beatriz Nogueira",
                                    email: "beatriz@exemplo.com",
                                    senhaHash: AppStore.gerarHash("123456"),
                                    telefone: "(00) 90000-0000", cidade: "Sua cidade",
                                    linguas: "Libras", formacao: "Letras-Libras, 2022")

    static let dadosDoCadastro = DadosBasicos(nome: "Maria Souza", email: "maria@exemplo.com",
                                              senhaHash: "x", provedor: nil, provedorID: "")

    static var daquiATresDias: Date { Date().addingTimeInterval(3 * 24 * 3600) }

    // Sem ninguém logado (telas de entrada).
    static func semLogin() -> AppStore {
        AppStore(emMemoria: true)
    }

    // Contratante logado, com um agendamento já feito.
    static func comContratante() -> AppStore {
        let loja = AppStore(emMemoria: true)
        _ = try? loja.criarConta(interprete)
        _ = try? loja.criarConta(contratante)
        _ = try? loja.agendar(interprete: interprete.id, inicio: daquiATresDias,
                              local: "Rua Exemplo, 100", objetivo: "Palestra aberta ao público")
        return loja
    }

    // Intérprete logado, com um pedido recebido.
    static func comInterprete() -> AppStore {
        let loja = comContratante()
        _ = try? loja.entrar(email: interprete.email, senha: "123456")
        return loja
    }
}
