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
}

struct Agendamento: Identifiable, Codable, Hashable {
    var id = UUID()
    var interpreteID: UUID
    var contratanteID: UUID
    var inicio: Date
    var local: String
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
