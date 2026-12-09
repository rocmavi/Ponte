import SwiftUI

// Dados de exemplo usados pelos #Preview de cada tela (painel Canvas do Xcode).
// Nada daqui é salvo no aparelho: usa AppStore(emMemoria: true).
enum PreviewDados {
    static let contratante = Usuario(papel: .contratante, nome: "Maria Souza",
                                     email: "maria@exemplo.com",
                                     senhaHash: AppStore.gerarHash("123456"),
                                     telefone: "(00) 90000-0000", cidade: "Sua cidade",
                                     organizacao: "Aurora Eventos", tipoContratante: "Empresa",
                                     resumo: "Produtora de eventos que busca acessibilidade em Libras.")

    static let interprete = Usuario(papel: .interprete, nome: "Beatriz Nogueira",
                                    email: "beatriz@exemplo.com",
                                    senhaHash: AppStore.gerarHash("123456"),
                                    telefone: "(00) 98888-8888", cidade: "Sua cidade",
                                    linguas: "Libras", formacao: "Letras-Libras, 2022",
                                    redesSociais: "@beatriz.libras", areasDeAtuacao: "Educação e Eventos",
                                    resumo: "Intérprete de Libras em escolas e eventos.")

    static let dadosDoCadastro = DadosBasicos(nome: "Maria Souza", email: "maria@exemplo.com",
                                              senhaHash: "x", provedor: nil, provedorID: "")

    // Daqui a 3 dias úteis, às 14:00 (evita cair no fim de semana).
    static var daquiATresDias: Date {
        let calendario = Calendar.current
        var data = calendario.date(byAdding: .day, value: 3, to: Date()) ?? Date()
        while calendario.isDateInWeekend(data) {
            data = calendario.date(byAdding: .day, value: 1, to: data) ?? data
        }
        return calendario.date(bySettingHour: 14, minute: 0, second: 0, of: data) ?? data
    }

    // Sem ninguém logado (telas de entrada).
    static func semLogin() -> AppStore {
        AppStore(emMemoria: true)
    }

    // Contratante logado, com um pedido feito (aguardando resposta).
    static func comContratante() -> AppStore {
        let loja = AppStore(emMemoria: true)
        try? loja.criarConta(interprete)
        try? loja.criarConta(contratante)
        let inicio = daquiATresDias
        _ = try? loja.agendar(interprete: interprete.id, inicio: inicio,
                              fim: inicio.addingTimeInterval(2 * 3600),
                              local: "Rua Exemplo, 100",
                              objetivo: "Interpretar a palestra de abertura do evento.")
        return loja
    }

    // Intérprete logado, com um pedido recebido.
    static func comInterprete() -> AppStore {
        let loja = comContratante()
        try? loja.entrar(email: interprete.email, senha: "123456")
        return loja
    }

    // Intérprete logado, pedido já aceito e uma mensagem na conversa.
    static func comConversa() -> AppStore {
        let loja = comInterprete()
        if let id = loja.agendamentos.first?.id {
            loja.responderAgendamento(id: id, aceitar: true)
            loja.enviarMensagem(agendamentoID: id, texto: "Olá! Pedido aceito. Vamos combinar os detalhes?")
        }
        return loja
    }
}
