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
    case periodoInvalido

    var errorDescription: String? {
        switch self {
        case .nomeVazio: return "Escreva o seu nome."
        case .emailInvalido: return "Escreva um e-mail válido, como nome@email.com."
        case .emailEmUso: return "Já existe uma conta com esse e-mail."
        case .senhaCurta: return "A senha precisa ter pelo menos 6 caracteres."
        case .senhasDiferentes: return "As senhas não são iguais."
        case .credenciaisInvalidas: return "E-mail ou senha incorretos."
        case .contaNaoEncontrada: return "Não encontramos uma conta com senha para esse e-mail."
        case .semUsuario: return "Entre como contratante para fazer um pedido."
        case .dataNoPassado: return "Escolha uma data e um horário no futuro."
        case .periodoInvalido: return "O horário de fim precisa ser depois do início."
        }
    }
}

// Guarda tudo em memória e salva em UserDefaults (formato JSON); as fotos ficam em arquivos.
// Serve para testar o MVP em UM aparelho. Para duas pessoas usarem de verdade
// (cada uma no seu celular), troque por um servidor.
@Observable
final class AppStore {
    private(set) var usuarios: [Usuario] = []
    private(set) var agendamentos: [Agendamento] = []
    private(set) var mensagens: [Mensagem] = []
    private(set) var usuarioAtual: Usuario?
    private var leituras: [String: Date] = [:]   // última vez que cada pessoa abriu cada conversa

    private let chave = "ponte.dados.v7"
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

    // MARK: - Privacidade

    // O telefone e as redes do intérprete só aparecem depois que ele aceita um pedido
    // desse contratante. (Para o intérprete ver o contato do contratante vale a mesma regra:
    // veja PerfilContratanteView, que usa o status do pedido.)
    func podeVerContatoDoInterprete(_ interprete: Usuario) -> Bool {
        guard let atual = usuarioAtual else { return false }
        return agendamentos.contains {
            $0.interpreteID == interprete.id && $0.contratanteID == atual.id && $0.status == .aceito
        }
    }

    // MARK: - Pedido

    // O contratante só informa dia, início, fim, local e objetivo.
    // O horário é informativo: quem decide se aceita é o intérprete.
    @discardableResult
    func agendar(interprete id: UUID, inicio: Date, fim: Date, local: String, objetivo: String) throws -> Agendamento {
        guard let contratante = usuarioAtual, contratante.papel == .contratante else {
            throw ErroApp.semUsuario
        }
        guard fim > inicio else { throw ErroApp.periodoInvalido }
        guard inicio > Date() else { throw ErroApp.dataNoPassado }

        let novo = Agendamento(interpreteID: id,
                               contratanteID: contratante.id,
                               inicio: inicio,
                               fim: fim,
                               local: local.trimmingCharacters(in: .whitespacesAndNewlines),
                               objetivo: objetivo.trimmingCharacters(in: .whitespacesAndNewlines))
        agendamentos.append(novo)
        salvar()
        return novo
    }

    // Só o intérprete do pedido responde, e só uma vez (a decisão é final).
    func responderAgendamento(id: UUID, aceitar: Bool) {
        guard let atual = usuarioAtual, atual.papel == .interprete,
              let indice = agendamentos.firstIndex(where: { $0.id == id }),
              agendamentos[indice].interpreteID == atual.id,
              agendamentos[indice].status == .pendente else { return }
        agendamentos[indice].status = aceitar ? .aceito : .recusado
        salvar()
    }

    // MARK: - Conversa

    func mensagens(doAgendamento id: UUID) -> [Mensagem] {
        mensagens.filter { $0.agendamentoID == id }.sorted { $0.data < $1.data }
    }

    // Só os dois participantes conversam, e só depois que o intérprete aceitou.
    func podeConversar(no agendamento: Agendamento) -> Bool {
        guard let atual = usuarioAtual, agendamento.status == .aceito else { return false }
        return atual.id == agendamento.interpreteID || atual.id == agendamento.contratanteID
    }

    // Conversas do usuário atual: pedidos aceitos, da mensagem mais recente para a mais antiga.
    var conversas: [Agendamento] {
        guard let atual = usuarioAtual else { return [] }
        return agendamentos
            .filter { $0.status == .aceito && ($0.interpreteID == atual.id || $0.contratanteID == atual.id) }
            .sorted { (ultimaData($0)) > (ultimaData($1)) }
    }

    private func ultimaData(_ agendamento: Agendamento) -> Date {
        mensagens(doAgendamento: agendamento.id).last?.data ?? agendamento.inicio
    }

    private func chaveDeLeitura(_ agendamentoID: UUID) -> String? {
        guard let atual = usuarioAtual else { return nil }
        return "\(atual.id.uuidString)|\(agendamentoID.uuidString)"
    }

    // Quantas mensagens do outro lado ainda não foram vistas nesta conversa.
    func naoLidas(agendamentoID: UUID) -> Int {
        guard let atual = usuarioAtual, let chave = chaveDeLeitura(agendamentoID) else { return 0 }
        let visto = leituras[chave] ?? .distantPast
        return mensagens.filter {
            $0.agendamentoID == agendamentoID && $0.autorID != atual.id && $0.data > visto
        }.count
    }

    var totalNaoLidas: Int {
        conversas.reduce(0) { $0 + naoLidas(agendamentoID: $1.id) }
    }

    func marcarComoLida(agendamentoID: UUID) {
        guard let chave = chaveDeLeitura(agendamentoID), naoLidas(agendamentoID: agendamentoID) > 0 else { return }
        leituras[chave] = Date()
        salvar()
    }

    func enviarMensagem(agendamentoID: UUID, texto: String) {
        let limpo = texto.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !limpo.isEmpty, let atual = usuarioAtual,
              let agendamento = agendamento(id: agendamentoID),
              podeConversar(no: agendamento) else { return }
        mensagens.append(Mensagem(agendamentoID: agendamentoID, autorID: atual.id, texto: limpo))
        salvar()
    }

    // MARK: - Armazenamento

    private struct Dados: Codable {
        var usuarios: [Usuario]
        var agendamentos: [Agendamento]
        var mensagens: [Mensagem]
        var leituras: [String: Date]? = nil
    }

    private func salvar() {
        guard persistir else { return }
        let dados = Dados(usuarios: usuarios, agendamentos: agendamentos, mensagens: mensagens, leituras: leituras)
        if let json = try? JSONEncoder().encode(dados) {
            UserDefaults.standard.set(json, forKey: chave)
        }
    }

    private func carregar() {
        guard let json = UserDefaults.standard.data(forKey: chave),
              let dados = try? JSONDecoder().decode(Dados.self, from: json) else { return }
        usuarios = dados.usuarios
        agendamentos = dados.agendamentos
        mensagens = dados.mensagens
        leituras = dados.leituras ?? [:]
    }

    // Intérpretes de exemplo, para a lista não ficar vazia no primeiro teste.
    // Eles não têm senha, então ninguém consegue entrar com essas contas.
    private func semearInterpretesDeExemplo() {
        usuarios = [
            Usuario(papel: .interprete, nome: "Júlia Andrade", email: "julia.andrade@exemplo.com", senhaHash: "",
                    telefone: "(00) 91111-1111", cidade: "Sua cidade", linguas: "Libras",
                    formacao: "Letras-Libras, 2022", redesSociais: "@julia.libras",
                    areasDeAtuacao: "Artes e Cultura",
                    resumo: "Intérprete de Libras com experiência em teatro, museus e shows."),
            Usuario(papel: .interprete, nome: "Rafael Lima", email: "rafael.lima@exemplo.com", senhaHash: "",
                    telefone: "(00) 92222-2222", cidade: "Sua cidade", linguas: "Libras",
                    formacao: "Prolibras", redesSociais: "linkedin.com/in/rafaellima",
                    areasDeAtuacao: "Política e Eventos",
                    resumo: "Atuo em eventos, audiências e conferências."),
            Usuario(papel: .interprete, nome: "Camila Duarte", email: "camila.duarte@exemplo.com", senhaHash: "",
                    telefone: "(00) 93333-3333", cidade: "Sua cidade", linguas: "Inglês, Espanhol",
                    formacao: "Bacharelado em Letras", redesSociais: "@camila.interprete",
                    areasDeAtuacao: "Saúde e Educação",
                    resumo: "Interpretação simultânea e consecutiva em aulas e consultas.")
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
