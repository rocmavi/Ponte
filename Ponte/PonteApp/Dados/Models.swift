import Foundation

enum PapelUsuario: String, Codable, Hashable {
    case contratante
    case interprete
}

// Um único tipo para os dois lados do app; os campos que não se aplicam ficam vazios.
struct Usuario: Identifiable, Codable, Hashable {
    var id = UUID()
    var papel: PapelUsuario
    var nome: String
    var senhaHash: String
    var email: String? = nil
    var telefone = ""
    var cidade = ""
    var organizacao = ""
    var tipoContratante = ""
    var linguas = ""
    var formacao = ""
    var disponivel = true
}

struct Agendamento: Identifiable, Codable, Hashable {
    var id = UUID()
    var interpreteID: UUID
    var contratanteID: UUID
    var inicio: Date
    var local: String
}

// Rotas de navegação das telas de entrada (antes de ter conta).
enum RotaEntrada: Hashable {
    case entrar
    case criarConta(PapelUsuario)
    case cadastro(PapelUsuario, nome: String, email: String, senhaHash: String)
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
