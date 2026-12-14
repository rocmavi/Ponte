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
    var fotoVersao = 0              // maior que 0 = tem foto (aumenta a cada foto nova); 0 ou negativo = sem foto
    var redesSociais = ""           // Instagram, LinkedIn etc. (texto livre); intérprete e solicitante
    var areasDeAtuacao = ""         // intérprete: texto livre
    var resumo = ""                 // opcional, só no perfil (intérprete: "Sobre mim")
    var horarios: [DisponibilidadeDia] = DisponibilidadeDia.padrao
    var portfolio: String? = nil    // link do portfólio (site, Drive, Behance, YouTube...); opcional

    var anexoNome: String? = nil    // arquivo anexado ao portfólio (PDF, imagem...); opcional
    var anexoVersao: Int? = nil     // maior que 0 = tem arquivo (aumenta a cada arquivo novo)

    var temAnexo: Bool { (anexoVersao ?? 0) > 0 }
    var temPortfolio: Bool { !(portfolio ?? "").trimmingCharacters(in: .whitespaces).isEmpty }
}

enum StatusAgendamento: String, Codable, Hashable {
    case pendente
    case aceito
    case recusado
    case cancelado   // o intérprete cancelou depois de aceitar

    var texto: String {
        switch self {
        case .pendente: return "Aguardando resposta"
        case .aceito: return "Aceito"
        case .recusado: return "Recusado"
        case .cancelado: return "Cancelado"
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

// Trabalho que o próprio intérprete anota na agenda (fica só neste aparelho).
// Solicitações aceitas entram na agenda sozinhas, sem precisar deste tipo.
struct Trabalho: Identifiable, Codable, Hashable {
    var id = UUID()
    var donoID: UUID
    var titulo: String
    var inicio: Date
    var fim: Date
    var local = ""
    var observacao = ""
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
}

enum Aba: Hashable {
    case inicio
    case lista
}

// Uma faixa de horário em que o intérprete atende, em um dia da semana.
// O mesmo dia pode ter várias faixas (ex.: segunda das 09:00 às 12:00 e das 14:00 às 18:00).
// diaDaSemana segue o Calendar: 1 = domingo ... 7 = sábado.
struct DisponibilidadeDia: Codable, Hashable, Identifiable {
    var id = UUID()
    var diaDaSemana: Int
    var ativo: Bool
    var inicio: Int     // minutos desde 00:00
    var fim: Int

    init(id: UUID = UUID(), diaDaSemana: Int, ativo: Bool, inicio: Int, fim: Int) {
        self.id = id
        self.diaDaSemana = diaDaSemana
        self.ativo = ativo
        self.inicio = inicio
        self.fim = fim
    }

    // Dados salvos antes não tinham "id": gera um na hora de ler.
    enum CodingKeys: String, CodingKey { case id, diaDaSemana, ativo, inicio, fim }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = (try? c.decode(UUID.self, forKey: .id)) ?? UUID()
        diaDaSemana = try c.decode(Int.self, forKey: .diaDaSemana)
        ativo = try c.decode(Bool.self, forKey: .ativo)
        inicio = try c.decode(Int.self, forKey: .inicio)
        fim = try c.decode(Int.self, forKey: .fim)
    }

    // O "id" não conta na comparação: assim ler o mesmo dado de novo não parece uma mudança.
    static func == (a: DisponibilidadeDia, b: DisponibilidadeDia) -> Bool {
        a.diaDaSemana == b.diaDaSemana && a.ativo == b.ativo && a.inicio == b.inicio && a.fim == b.fim
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(diaDaSemana)
        hasher.combine(ativo)
        hasher.combine(inicio)
        hasher.combine(fim)
    }

    static let nomes = ["", "Domingo", "Segunda-feira", "Terça-feira", "Quarta-feira",
                        "Quinta-feira", "Sexta-feira", "Sábado"]
    static let nomesCurtos = ["", "Domingo", "Segunda", "Terça", "Quarta", "Quinta", "Sexta", "Sábado"]
    static let abreviacoes = ["", "dom", "seg", "ter", "qua", "qui", "sex", "sáb"]
    // Segunda primeiro, domingo por último.
    static let ordemDosDias = [2, 3, 4, 5, 6, 7, 1]

    // Segunda a sexta, 09:00 às 18:00.
    static var padrao: [DisponibilidadeDia] {
        (2...6).map { dia in
            DisponibilidadeDia(diaDaSemana: dia, ativo: true, inicio: 9 * 60, fim: 18 * 60)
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
    // "Mecânica, Saúde; Eventos" vira ["Mecânica", "Saúde", "Eventos"] (cada uma vira uma etiqueta).
    var areasEmEtiquetas: [String] {
        var vistas: [String] = []
        let partes = areasDeAtuacao.components(separatedBy: CharacterSet(charactersIn: ",;/\n"))
        for parte in partes {
            let limpa = parte.trimmingCharacters(in: .whitespaces)
            guard !limpa.isEmpty,
                  !vistas.contains(where: { $0.localizedCaseInsensitiveCompare(limpa) == .orderedSame }) else { continue }
            vistas.append(limpa)
        }
        return vistas
    }

    // As faixas ligadas de um dia, da mais cedo para a mais tarde.
    func faixas(do dia: Int) -> [DisponibilidadeDia] {
        horarios.filter { $0.diaDaSemana == dia && $0.ativo }.sorted { $0.inicio < $1.inicio }
    }

    // O horário de atendimento (dia da semana e faixas de horas) cobre esse momento?
    func atendeNo(momento: Date) -> Bool {
        let calendario = Calendar.current
        let dia = calendario.component(.weekday, from: momento)
        let c = calendario.dateComponents([.hour, .minute], from: momento)
        let minutos = (c.hour ?? 0) * 60 + (c.minute ?? 0)
        return faixas(do: dia).contains { minutos >= $0.inicio && minutos < $0.fim }
    }

    var temHorarios: Bool { horarios.contains { $0.ativo && $0.fim > $0.inicio } }

    // Usado só como aviso: o pedido nunca é bloqueado por causa disso.
    func atendeEm(inicio: Date, fim: Date) -> Bool {
        let calendario = Calendar.current
        guard calendario.isDate(inicio, inSameDayAs: fim) else { return false }
        let dia = calendario.component(.weekday, from: inicio)
        let c1 = calendario.dateComponents([.hour, .minute], from: inicio)
        let c2 = calendario.dateComponents([.hour, .minute], from: fim)
        let m1 = (c1.hour ?? 0) * 60 + (c1.minute ?? 0)
        let m2 = (c2.hour ?? 0) * 60 + (c2.minute ?? 0)
        return faixas(do: dia).contains { m1 >= $0.inicio && m2 <= $0.fim }
    }

    // Uma linha por dia, por exemplo:
    // "Segunda: 13:00 às 15:00"
    // "Terça: 09:00 às 12:00 e 14:00 às 18:00"
    var resumoDosHorarios: String {
        let linhas = DisponibilidadeDia.ordemDosDias.compactMap { dia -> String? in
            let faixas = faixas(do: dia).filter { $0.fim > $0.inicio }
            guard !faixas.isEmpty else { return nil }
            let textos = faixas.map(\.texto).joined(separator: " e ")
            return "\(DisponibilidadeDia.nomesCurtos[dia]): \(textos)"
        }
        return linhas.isEmpty ? "Não informado" : linhas.joined(separator: "\n")
    }
}
