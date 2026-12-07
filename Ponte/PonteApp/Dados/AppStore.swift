import Foundation
import Observation
import CryptoKit

enum ErroApp: LocalizedError {
    case nomeVazio
    case emailInvalido
    case emailEmUso
    case senhaCurta
    case senhasDiferentes
    case credenciaisInvalidas
    case semUsuario
    case dataNoPassado
    case horarioOcupado

    var errorDescription: String? {
        switch self {
        case .nomeVazio: return "Escreva o seu nome."
        case .emailInvalido: return "Escreva um e-mail válido."
        case .emailEmUso: return "Já existe uma conta com esse e-mail."
        case .senhaCurta: return "A senha precisa ter pelo menos 6 caracteres."
        case .senhasDiferentes: return "As senhas não são iguais."
        case .credenciaisInvalidas: return "E-mail ou senha incorretos."
        case .semUsuario: return "Entre como contratante para agendar."
        case .dataNoPassado: return "Escolha uma data e um horário no futuro."
        case .horarioOcupado: return "Esse intérprete já tem um atendimento nesse horário. Escolha outro horário."
        }
    }
}

// Guarda tudo em memória e salva em UserDefaults (formato JSON).
// Para usar com várias pessoas de verdade, troque por um servidor compartilhado.
@Observable
final class AppStore {
    private(set) var usuarios: [Usuario] = []
    private(set) var agendamentos: [Agendamento] = []
    private(set) var usuarioAtual: Usuario?

    private let chave = "ponte.dados.v1"

    init() {
        carregar()
        if usuarios.isEmpty { semearInterpretesDeExemplo() }
    }

    var interpretesDisponiveis: [Usuario] {
        usuarios.filter { $0.papel == .interprete && $0.disponivel }
    }

    func usuario(id: UUID) -> Usuario? {
        usuarios.first { $0.id == id }
    }

    func agendamento(id: UUID) -> Agendamento? {
        agendamentos.first { $0.id == id }
    }

    func agendamentos(doInterprete id: UUID) -> [Agendamento] {
        agendamentos.filter { $0.interpreteID == id }.sorted { $0.inicio < $1.inicio }
    }

    func agendamentos(doContratante id: UUID) -> [Agendamento] {
        agendamentos.filter { $0.contratanteID == id }.sorted { $0.inicio < $1.inicio }
    }

    static func gerarHash(_ senha: String) -> String {
        SHA256.hash(data: Data(senha.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    func validarCriacaoDeConta(nome: String, email: String, senha: String, confirmacao: String) throws {
        let nomeLimpo = nome.trimmingCharacters(in: .whitespaces)
        let emailLimpo = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !nomeLimpo.isEmpty else { throw ErroApp.nomeVazio }
        guard emailLimpo.contains("@"), emailLimpo.split(separator: "@").last?.contains(".") == true else {
            throw ErroApp.emailInvalido
        }
        guard !usuarios.contains(where: { mesmoEmail($0.email ?? "", emailLimpo) }) else {
            throw ErroApp.emailEmUso
        }
        guard senha.count >= 6 else { throw ErroApp.senhaCurta }
        guard senha == confirmacao else { throw ErroApp.senhasDiferentes }
    }

    func criarConta(_ novo: Usuario) {
        usuarios.append(novo)
        usuarioAtual = novo
        salvar()
    }

    func entrar(email: String, senha: String) throws {
        let emailLimpo = email.trimmingCharacters(in: .whitespacesAndNewlines)
        let hash = Self.gerarHash(senha)
        guard let usuario = usuarios.first(where: {
            mesmoEmail($0.email ?? "", emailLimpo) && !$0.senhaHash.isEmpty && $0.senhaHash == hash
        }) else {
            throw ErroApp.credenciaisInvalidas
        }
        usuarioAtual = usuario
    }

    func sair() {
        usuarioAtual = nil
    }

    func atualizarUsuarioAtual(_ alteracao: (inout Usuario) -> Void) {
        guard var usuario = usuarioAtual,
              let indice = usuarios.firstIndex(where: { $0.id == usuario.id }) else { return }
        alteracao(&usuario)
        usuarios[indice] = usuario
        usuarioAtual = usuario
        salvar()
    }

    func horarioLivre(interprete id: UUID, inicio: Date) -> Bool {
        !agendamentos.contains {
            $0.interpreteID == id && abs($0.inicio.timeIntervalSince(inicio)) < 3600
        }
    }

    @discardableResult
    func agendar(interprete id: UUID, inicio: Date, local: String) throws -> Agendamento {
        guard let contratante = usuarioAtual, contratante.papel == .contratante else {
            throw ErroApp.semUsuario
        }
        guard inicio > Date() else { throw ErroApp.dataNoPassado }
        guard horarioLivre(interprete: id, inicio: inicio) else { throw ErroApp.horarioOcupado }

        let novo = Agendamento(interpreteID: id,
                               contratanteID: contratante.id,
                               inicio: inicio,
                               local: local.trimmingCharacters(in: .whitespaces))
        agendamentos.append(novo)
        salvar()
        return novo
    }

    private struct Dados: Codable {
        var usuarios: [Usuario]
        var agendamentos: [Agendamento]
    }

    private func salvar() {
        let dados = Dados(usuarios: usuarios, agendamentos: agendamentos)
        if let json = try? JSONEncoder().encode(dados) {
            UserDefaults.standard.set(json, forKey: chave)
        }
    }

    private func carregar() {
        guard let json = UserDefaults.standard.data(forKey: chave),
              let dados = try? JSONDecoder().decode(Dados.self, from: json) else { return }
        usuarios = dados.usuarios
        agendamentos = dados.agendamentos
    }

    private func mesmoEmail(_ a: String, _ b: String) -> Bool {
        a.compare(b, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame
    }

    private func semearInterpretesDeExemplo() {
        usuarios = [
            Usuario(papel: .interprete, nome: "Júlia Andrade", senhaHash: "",
                    cidade: "Sua cidade", linguas: "Libras", formacao: "Letras-Libras, 2022"),
            Usuario(papel: .interprete, nome: "Rafael Lima", senhaHash: "",
                    cidade: "Sua cidade", linguas: "Libras", formacao: "Prolibras"),
            Usuario(papel: .interprete, nome: "Camila Duarte", senhaHash: "",
                    cidade: "Sua cidade", linguas: "Inglês, Espanhol", formacao: "Bacharelado em Letras")
        ]
        salvar()
    }
}
