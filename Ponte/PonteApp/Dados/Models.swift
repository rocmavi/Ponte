import Foundation

enum PapelUsuario: String, Codable, Hashable {
    case contratante
    case interprete
}

enum ProvedorSocial: String, Codable, Hashable {
    case apple      // "iCloud" (Entrar com a Apple)
    case google     // Gmail
    case linkedin
}

// Um único tipo para os dois lados do app; os campos que não se aplicam ficam vazios.
struct Usuario: Identifiable, Codable, Hashable {
    var id = UUID()
    var papel: PapelUsuario
    var nome: String
    var email: String
    var senhaHash: String           // vazio quando a conta foi criada por login social
    var provedor: ProvedorSocial? = nil
    var provedorID = ""             // identificador devolvido por Apple, Google ou LinkedIn
    var telefone = ""
    var cidade = ""
    var organizacao = ""            // contratante: nome da empresa, escola ou evento
    var tipoContratante = ""        // contratante: Empresa, Escola ou faculdade, Eventos, Pessoa física
    var linguas = ""                // intérprete: por exemplo "Libras, Inglês"
    var formacao = ""               // intérprete: formação ou certificação (texto livre)
    var disponivel = true           // intérprete: aparece na lista de disponíveis
    var fotoVersao = 0              // 0 = sem foto; aumenta a cada foto nova
    var redesSociais = ""           // intérprete: Instagram, LinkedIn etc. (texto livre)
    var areasDeAtuacao = ""         // intérprete: texto livre
    var resumo = ""                 // opcional, só no perfil (intérprete: "Sobre mim")
    var horarios: [DisponibilidadeDia] = DisponibilidadeDia.padrao
}

enum StatusAgendamento: String, Codable, Hashable {
    case pendente
    case aceito
    case recusado

    var texto: String {
        switch self {
        case .pendente: return "Aguardando resposta"
        case .aceito: return "Aceito"
        case .recusado: return "Recusado"
        }
    }
}

struct Agendamento: Identifiable, Codable, Hashable {
    var id = UUID()
    var interpreteID: UUID
    var contratanteID: UUID
    var inicio: Date
    var fim: Date
    var local: String
    var objetivo = ""
    var status: StatusAgendamento = .pendente
}

struct Mensagem: Identifiable, Codable, Hashable {
    var id = UUID()
    var agendamentoID: UUID
    var autorID: UUID
    var texto: String
    var data = Date()
}

// Conta devolvida por um login social (Apple, Google ou LinkedIn).
struct ContaSocial: Hashable {
    var provedor: ProvedorSocial
    var id: String
    var email: String
    var nome: String
}

// Dados coletados antes do cadastro do perfil (por e-mail e senha, ou por login social).
struct DadosBasicos: Hashable {
    var nome: String
    var email: String
    var senhaHash: String
    var provedor: ProvedorSocial?
    var provedorID: String
}

// Rotas de navegação das telas de entrada (antes de ter conta).
enum RotaEntrada: Hashable {
    case entrar
    case criarConta(PapelUsuario)
    case esqueciSenha
    case cadastro(PapelUsuario, DadosBasicos)
}

// Rotas do fluxo de pedido (aba do contratante).
enum RotaAgendamento: Hashable {
    case perfilInterprete(UUID)
    case dataHorario(UUID)
    case revisao(UUID, Date, Date)   // intérprete, início, fim
    case confirmado(UUID)
}

enum Aba: Hashable {
    case inicio
    case lista
    case conversas
    case perfil
}

// Horário em que o intérprete costuma atender, em um dia da semana.
// diaDaSemana segue o Calendar: 1 = domingo ... 7 = sábado.
struct DisponibilidadeDia: Codable, Hashable, Identifiable {
    var diaDaSemana: Int
    var ativo: Bool
    var inicio: Int     // minutos desde 00:00
    var fim: Int

    var id: Int { diaDaSemana }

    static let nomes = ["", "Domingo", "Segunda-feira", "Terça-feira", "Quarta-feira",
                        "Quinta-feira", "Sexta-feira", "Sábado"]
    static let abreviacoes = ["", "dom", "seg", "ter", "qua", "qui", "sex", "sáb"]

    // Segunda a sexta, 09:00 às 18:00.
    static var padrao: [DisponibilidadeDia] {
        (1...7).map { dia in
            DisponibilidadeDia(diaDaSemana: dia, ativo: (2...6).contains(dia), inicio: 9 * 60, fim: 18 * 60)
        }
    }

    static func texto(minutos: Int) -> String {
        String(format: "%02d:%02d", minutos / 60, minutos % 60)
    }

    var texto: String {
        "\(Self.texto(minutos: inicio)) às \(Self.texto(minutos: fim))"
    }
}

extension Usuario {
    var temHorarios: Bool { horarios.contains { $0.ativo } }

    // Usado só como aviso: o pedido nunca é bloqueado por causa disso.
    func atendeEm(inicio: Date, fim: Date) -> Bool {
        let calendario = Calendar.current
        let dia = calendario.component(.weekday, from: inicio)
        guard let regra = horarios.first(where: { $0.diaDaSemana == dia && $0.ativo }) else { return false }
        let c1 = calendario.dateComponents([.hour, .minute], from: inicio)
        let c2 = calendario.dateComponents([.hour, .minute], from: fim)
        let m1 = (c1.hour ?? 0) * 60 + (c1.minute ?? 0)
        let m2 = (c2.hour ?? 0) * 60 + (c2.minute ?? 0)
        guard calendario.isDate(inicio, inSameDayAs: fim) else { return false }
        return m1 >= regra.inicio && m2 <= regra.fim
    }

    // Ex.: "seg a sex, 09:00 às 18:00" ou "seg, qua, 09:00 às 12:00; sáb, 10:00 às 14:00"
    var resumoDosHorarios: String {
        let ativos = horarios.filter { $0.ativo }
        guard !ativos.isEmpty else { return "Não informado" }
        var grupos: [(String, [Int])] = []
        for item in ativos {
            if let i = grupos.firstIndex(where: { $0.0 == item.texto }) {
                grupos[i].1.append(item.diaDaSemana)
            } else {
                grupos.append((item.texto, [item.diaDaSemana]))
            }
        }
        return grupos.map { texto, dias in
            let nomes = dias.map { DisponibilidadeDia.abreviacoes[$0] }.joined(separator: ", ")
            return "\(nomes): \(texto)"
        }.joined(separator: "\n")
    }
}
