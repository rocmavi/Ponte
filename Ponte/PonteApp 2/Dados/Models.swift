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
    var formacao = ""               // intérprete: formação ou certificação (texto livre no MVP)
    var disponivel = true           // intérprete: aparece na lista de disponíveis
    var fotoVersao = 0              // 0 = sem foto; aumenta a cada foto nova
    var redesSociais = ""           // intérprete: Instagram, LinkedIn etc. (texto livre)
    var areasDeAtuacao = ""         // intérprete: área em que atua, escrita por ele (texto livre)
    var resumo = ""                 // "Sobre a empresa ou sobre você" (contratante) / "Sobre mim" (intérprete)
    var horarios = DisponibilidadeDia.padrao   // intérprete: dias e horas em que atende
}
// Horário em que o intérprete atende em um dia da semana.
struct DisponibilidadeDia: Codable, Hashable, Identifiable {
    var diaDaSemana: Int      // 1 = domingo ... 7 = sábado (mesmo número do Calendar)
    var ativo: Bool
    var inicio: Int           // minutos desde a meia-noite (540 = 09:00)
    var fim: Int              // minutos desde a meia-noite (1080 = 18:00)

    var id: Int { diaDaSemana }

    static let nomes = ["Domingo", "Segunda", "Terça", "Quarta", "Quinta", "Sexta", "Sábado"]
    static let abreviacoes = ["Dom", "Seg", "Ter", "Qua", "Qui", "Sex", "Sáb"]

    // Padrão de quem acabou de se cadastrar: segunda a sexta, das 09:00 às 18:00.
    static var padrao: [DisponibilidadeDia] {
        (1...7).map { dia in
            DisponibilidadeDia(diaDaSemana: dia, ativo: (2...6).contains(dia), inicio: 9 * 60, fim: 18 * 60)
        }
    }

    static func texto(_ minutos: Int) -> String {
        String(format: "%02d:%02d", minutos / 60, minutos % 60)
    }
}

extension Usuario {
    var temHorarios: Bool {
        horarios.contains { $0.ativo && $0.fim > $0.inicio }
    }

    // O atendimento dura 1 hora e precisa caber inteiro no horário do dia.
    func atendeEm(_ data: Date) -> Bool {
        let calendario = Calendar.current
        let dia = calendario.component(.weekday, from: data)
        let partes = calendario.dateComponents([.hour, .minute], from: data)
        let comecoDoAtendimento = (partes.hour ?? 0) * 60 + (partes.minute ?? 0)
        guard let janela = horarios.first(where: { $0.diaDaSemana == dia && $0.ativo }) else { return false }
        return comecoDoAtendimento >= janela.inicio && comecoDoAtendimento + 60 <= janela.fim
    }

    var resumoDosHorarios: String {
        let linhas = horarios
            .filter { $0.ativo && $0.fim > $0.inicio }
            .sorted { $0.diaDaSemana < $1.diaDaSemana }
            .map { "\(DisponibilidadeDia.abreviacoes[$0.diaDaSemana - 1]) \(DisponibilidadeDia.texto($0.inicio)) às \(DisponibilidadeDia.texto($0.fim))" }
        return linhas.isEmpty ? "Sem horários definidos" : linhas.joined(separator: "\n")
    }
}
struct Agendamento: Identifiable, Codable, Hashable {
    var id = UUID()
    var interpreteID: UUID
    var contratanteID: UUID
    var inicio: Date
    var local: String
    var objetivo = ""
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

// Rotas do fluxo de agendamento (aba do contratante).
enum RotaAgendamento: Hashable {
    case perfilInterprete(UUID)
    case dataHorario(UUID)
    case revisao(UUID, Date)
    case confirmado(UUID)
}

enum Aba: Hashable {
    case inicio
    case lista
    case perfil
}
