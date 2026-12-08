import Foundation
import Observation
import CryptoKit
import UIKit

enum ErroApp: LocalizedError {
    case nomeVazio
    case emailInvalido
    case emailEmUso
    case senhaCurta
    case senhasDiferentes
    case credenciaisInvalidas
    case contaNaoEncontrada
    case semUsuario
    case dataNoPassado
    case horarioOcupado
    case foraDoHorario

    var errorDescription: String? {
        switch self {
        case .nomeVazio: return "Escreva o seu nome."
        case .emailInvalido: return "Escreva um e-mail válido, como nome@email.com."
        case .emailEmUso: return "Já existe uma conta com esse e-mail."
        case .senhaCurta: return "A senha precisa ter pelo menos 6 caracteres."
        case .senhasDiferentes: return "As senhas não são iguais."
        case .credenciaisInvalidas: return "E-mail ou senha incorretos."
        case .contaNaoEncontrada: return "Não encontramos uma conta com senha para esse e-mail."
        case .semUsuario: return "Entre como contratante para agendar."
        case .dataNoPassado: return "Escolha uma data e um horário no futuro."
        case .horarioOcupado: return "Esse intérprete já tem um atendimento nesse horário. Escolha outro horário."
        case .foraDoHorario: return "O intérprete não atende nesse dia ou horário. Escolha um horário dentro da disponibilidade dele."
        }
    }
}

// Guarda tudo em memória e salva em UserDefaults (formato JSON); as fotos ficam em arquivos.
// Serve para testar o MVP em um aparelho. Para usar com várias pessoas de verdade,
// troque por um servidor (os dois lados precisam compartilhar os mesmos dados).
@Observable
final class AppStore {
    private(set) var usuarios: [Usuario] = []
    private(set) var agendamentos: [Agendamento] = []
    private(set) var usuarioAtual: Usuario?

    private let chave = "ponte.dados.v4"
    private let persistir: Bool
    private let cacheFotos = NSCache<NSString, UIImage>()

    // emMemoria: true não lê nem grava dados no aparelho (usado nos previews do Xcode).
    init(emMemoria: Bool = false) {
        persistir = !emMemoria
        if persistir { carregar() }
        if usuarios.isEmpty { semearInterpretesDeExemplo() }
    }

    // MARK: - Consultas

    var interpretesDisponiveis: [Usuario] {
        usuarios.filter { $0.papel == .interprete && $0.disponivel && $0.temHorarios }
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

    // MARK: - Conta

    static func gerarHash(_ senha: String) -> String {
        SHA256.hash(data: Data(senha.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    static func normalizar(_ email: String) -> String {
        email.trimmingCharacters(in: .whitespaces).lowercased()
    }

    static func emailValido(_ email: String) -> Bool {
        let e = normalizar(email)
        guard !e.contains(" "), let arroba = e.firstIndex(of: "@"), arroba != e.startIndex else { return false }
        let dominio = e[e.index(after: arroba)...]
        return dominio.contains(".") && !dominio.hasSuffix(".") && !dominio.hasPrefix(".") && !dominio.contains("@")
    }

    func emailEmUso(_ email: String) -> Bool {
        let alvo = Self.normalizar(email)
        return usuarios.contains { $0.email == alvo }
    }

    func validarCriacaoDeConta(nome: String, email: String, senha: String, confirmacao: String) throws {
        guard !nome.trimmingCharacters(in: .whitespaces).isEmpty else { throw ErroApp.nomeVazio }
        guard Self.emailValido(email) else { throw ErroApp.emailInvalido }
        guard !emailEmUso(email) else { throw ErroApp.emailEmUso }
        guard senha.count >= 6 else { throw ErroApp.senhaCurta }
        guard senha == confirmacao else { throw ErroApp.senhasDiferentes }
    }

    func criarConta(_ novo: Usuario) throws {
        guard !novo.nome.trimmingCharacters(in: .whitespaces).isEmpty else { throw ErroApp.nomeVazio }
        guard Self.emailValido(novo.email) else { throw ErroApp.emailInvalido }
        guard !emailEmUso(novo.email) else { throw ErroApp.emailEmUso }

        var conta = novo
        conta.nome = novo.nome.trimmingCharacters(in: .whitespaces)
        conta.email = Self.normalizar(novo.email)
        usuarios.append(conta)
        usuarioAtual = conta
        salvar()
    }

    func entrar(email: String, senha: String) throws {
        let alvo = Self.normalizar(email)
        let hash = Self.gerarHash(senha)
        guard let usuario = usuarios.first(where: {
            $0.email == alvo && !$0.senhaHash.isEmpty && $0.senhaHash == hash
        }) else {
            throw ErroApp.credenciaisInvalidas
        }
        usuarioAtual = usuario
    }

    // Devolve true se já existia uma conta ligada a esse login social (e entra nela).
    // Devolve false se a conta ainda não existe (a pessoa precisa fazer o cadastro).
    func entrarComSocial(_ conta: ContaSocial) throws -> Bool {
        if let existente = usuarios.first(where: { $0.provedor == conta.provedor && $0.provedorID == conta.id }) {
            usuarioAtual = existente
            return true
        }
        if !conta.email.isEmpty && emailEmUso(conta.email) {
            throw ErroApp.emailEmUso
        }
        return false
    }

    // Protótipo: troca a senha direto no aparelho, sem confirmar o e-mail.
    // No app final, isso vira um e-mail com link, enviado por um servidor.
    func redefinirSenha(email: String, novaSenha: String, confirmacao: String) throws {
        guard novaSenha.count >= 6 else { throw ErroApp.senhaCurta }
        guard novaSenha == confirmacao else { throw ErroApp.senhasDiferentes }
        let alvo = Self.normalizar(email)
        guard let indice = usuarios.firstIndex(where: { $0.email == alvo && !$0.senhaHash.isEmpty }) else {
            throw ErroApp.contaNaoEncontrada
        }
        usuarios[indice].senhaHash = Self.gerarHash(novaSenha)
        if usuarioAtual?.id == usuarios[indice].id { usuarioAtual = usuarios[indice] }
        salvar()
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

    // MARK: - Foto de perfil

    private var pastaDasFotos: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("fotos", isDirectory: true)
    }

    private func arquivoDaFoto(_ id: UUID) -> URL {
        pastaDasFotos.appendingPathComponent("\(id.uuidString).jpg")
    }

    func salvarFotoDoUsuarioAtual(_ dados: Data) {
        guard let usuario = usuarioAtual,
              let imagem = UIImage(data: dados),
              let jpeg = imagem.reduzida(ladoMaximo: 600).jpegData(compressionQuality: 0.8) else { return }
        try? FileManager.default.createDirectory(at: pastaDasFotos, withIntermediateDirectories: true)
        try? jpeg.write(to: arquivoDaFoto(usuario.id))
        atualizarUsuarioAtual { $0.fotoVersao += 1 }
    }

    func foto(de usuario: Usuario) -> UIImage? {
        guard usuario.fotoVersao > 0 else { return nil }
        let chaveDoCache = "\(usuario.id.uuidString)-\(usuario.fotoVersao)" as NSString
        if let guardada = cacheFotos.object(forKey: chaveDoCache) { return guardada }
        guard let dados = try? Data(contentsOf: arquivoDaFoto(usuario.id)),
              let imagem = UIImage(data: dados) else { return nil }
        cacheFotos.setObject(imagem, forKey: chaveDoCache)
        return imagem
    }

    // MARK: - Agendamento

    // Regra simples do MVP: cada atendimento ocupa 1 hora e o mesmo intérprete
    // não pode ter dois atendimentos que se sobreponham.
    func horarioLivre(interprete id: UUID, inicio: Date) -> Bool {
        !agendamentos.contains {
            $0.interpreteID == id && abs($0.inicio.timeIntervalSince(inicio)) < 3600
        }
    }

    @discardableResult
    func agendar(interprete id: UUID, inicio: Date, local: String, objetivo: String) throws -> Agendamento {
        guard let contratante = usuarioAtual, contratante.papel == .contratante else {
            throw ErroApp.semUsuario
        }
        guard inicio > Date() else { throw ErroApp.dataNoPassado }
        guard let interprete = usuario(id: id), interprete.atendeEm(inicio) else {
            throw ErroApp.foraDoHorario
        }
        guard horarioLivre(interprete: id, inicio: inicio) else { throw ErroApp.horarioOcupado }

        let novo = Agendamento(interpreteID: id,
                               contratanteID: contratante.id,
                               inicio: inicio,
                               local: local.trimmingCharacters(in: .whitespaces),
                               objetivo: objetivo.trimmingCharacters(in: .whitespacesAndNewlines))
        agendamentos.append(novo)
        salvar()
        return novo
    }
    // MARK: - Armazenamento

    private struct Dados: Codable {
        var usuarios: [Usuario]
        var agendamentos: [Agendamento]
    }

    private func salvar() {
        guard persistir else { return }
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

    // Intérpretes de exemplo, para a lista não ficar vazia no primeiro teste.
    // Eles não têm senha, então ninguém consegue entrar com essas contas.
    // Apague isto quando houver intérpretes de verdade.
    private func semearInterpretesDeExemplo() {
        usuarios = [
            Usuario(papel: .interprete, nome: "Júlia Andrade", email: "julia.andrade@exemplo.com", senhaHash: "",
                    cidade: "Sua cidade", linguas: "Libras", formacao: "Letras-Libras, 2022"),
            Usuario(papel: .interprete, nome: "Rafael Lima", email: "rafael.lima@exemplo.com", senhaHash: "",
                    cidade: "Sua cidade", linguas: "Libras", formacao: "Prolibras"),
            Usuario(papel: .interprete, nome: "Camila Duarte", email: "camila.duarte@exemplo.com", senhaHash: "",
                    cidade: "Sua cidade", linguas: "Inglês, Espanhol", formacao: "Bacharelado em Letras")
        ]
        salvar()
    }
}

extension UIImage {
    // Diminui a foto (para não pesar no aparelho).
    func reduzida(ladoMaximo: CGFloat) -> UIImage {
        let maior = max(size.width, size.height)
        guard maior > ladoMaximo else { return self }
        let escala = ladoMaximo / maior
        let novoTamanho = CGSize(width: size.width * escala, height: size.height * escala)
        return UIGraphicsImageRenderer(size: novoTamanho).image { _ in
            draw(in: CGRect(origin: .zero, size: novoTamanho))
        }
    }
}
