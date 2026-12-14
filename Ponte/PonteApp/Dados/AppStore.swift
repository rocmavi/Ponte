import Foundation
import Observation
import CryptoKit
import CloudKit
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
    case contaDeOutroAparelho
    case tituloVazio

    var errorDescription: String? {
        switch self {
        case .nomeVazio: return "Escreva o seu nome."
        case .emailInvalido: return "Escreva um e-mail válido, como nome@email.com."
        case .emailEmUso: return "Já existe uma conta com esse e-mail."
        case .senhaCurta: return "A senha precisa ter pelo menos 6 caracteres."
        case .senhasDiferentes: return "As senhas não são iguais."
        case .credenciaisInvalidas: return "E-mail ou senha incorretos."
        case .contaNaoEncontrada: return "Não encontramos uma conta com senha para esse e-mail."
        case .semUsuario: return "Entre como solicitante para solicitar um agendamento."
        case .dataNoPassado: return "Escolha uma data e um horário no futuro."
        case .periodoInvalido: return "O horário de fim precisa ser depois do início."
        case .tituloVazio: return "Escreva um título para o trabalho."
        case .contaDeOutroAparelho: return "Essa conta foi criada em outro aparelho, e a senha fica só nele. Entre com Apple ou Google, ou crie uma conta com outro e-mail."
        }
    }
}

// Guarda tudo em memória e salva em UserDefaults (formato JSON); as fotos ficam em arquivos.
// Além disso, sincroniza com o CloudKit (banco público): cadastros, pedidos e respostas
// aparecem nos outros aparelhos. Veja Nuvem.swift e o método sincronizar().
@Observable
final class AppStore {
    private(set) var usuarios: [Usuario] = []
    private(set) var agendamentos: [Agendamento] = []
    private(set) var trabalhos: [Trabalho] = []   // agenda pessoal do intérprete (só neste aparelho)
    private(set) var usuarioAtual: Usuario?
    private var agendamentosOcultos: Set<UUID> = []   // cancelados ou recusados que a pessoa apagou da lista (só neste aparelho)

    private let chave = "ponte.dados.v7"
    private let persistir: Bool
    private let nuvem: Nuvem?
    private let cacheFotos = NSCache<NSString, UIImage>()

    // Estado da sincronização com a nuvem.
    private(set) var avisoNuvem: String?
    private var sincronizando = false
    private var falhasSeguidas = 0
    private var perfisPendentes: Set<UUID> = []   // perfis alterados que ainda não foram enviados

    // emMemoria: true não lê nem grava dados no aparelho (usado nos previews do Xcode).
    init(emMemoria: Bool = false) {
        persistir = !emMemoria
        nuvem = emMemoria ? nil : Nuvem()
        if persistir { carregar() }
        if usuarios.isEmpty { semearInterpretesDeExemplo() }
    }

    // MARK: - Consultas

    // Os 3 intérpretes de exemplo só aparecem enquanto não existe nenhum intérprete de verdade.
    var interpretesDisponiveis: [Usuario] {
        let reais = usuarios.filter { $0.papel == .interprete && $0.disponivel && !Self.ehExemplo($0) }
        if !reais.isEmpty { return reais }
        return usuarios.filter { $0.papel == .interprete && $0.disponivel }
    }

    // Disponível = está no horário de atendimento E não tem nada marcado nesse momento
    // (solicitação aceita ou trabalho da agenda; os trabalhos pessoais só valem no aparelho do intérprete).
    func estaDisponivel(_ interprete: Usuario, em momento: Date = Date()) -> Bool {
        guard interprete.atendeNo(momento: momento) else { return false }
        return !temCompromisso(interprete: interprete.id, inicio: momento, fim: momento.addingTimeInterval(1))
    }

    // Já existe algo marcado (solicitação aceita ou trabalho) que cruza com esse período?
    func temCompromisso(interprete id: UUID, inicio: Date, fim: Date, ignorando: UUID? = nil) -> Bool {
        let aceito = agendamentos.contains {
            $0.interpreteID == id && $0.status == .aceito && $0.id != ignorando && $0.inicio < fim && inicio < $0.fim
        }
        let proprio = trabalhos.contains {
            $0.donoID == id && $0.id != ignorando && $0.inicio < fim && inicio < $0.fim
        }
        return aceito || proprio
    }

    func trabalhos(doInterprete id: UUID) -> [Trabalho] {
        trabalhos.filter { $0.donoID == id }
    }

    // Cria ou atualiza um trabalho da agenda.
    func salvarTrabalho(_ trabalho: Trabalho) throws {
        guard let atual = usuarioAtual, atual.papel == .interprete, trabalho.donoID == atual.id else { return }
        guard !trabalho.titulo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw ErroApp.tituloVazio
        }
        guard trabalho.fim > trabalho.inicio else { throw ErroApp.periodoInvalido }
        if let indice = trabalhos.firstIndex(where: { $0.id == trabalho.id }) {
            trabalhos[indice] = trabalho
        } else {
            trabalhos.append(trabalho)
        }
        salvar()
    }

    func apagarTrabalho(id: UUID) {
        guard let atual = usuarioAtual else { return }
        trabalhos.removeAll { $0.id == id && $0.donoID == atual.id }
        salvar()
    }

    private static func ehExemplo(_ usuario: Usuario) -> Bool {
        usuario.email.hasSuffix("@exemplo.com")
    }

    func usuario(id: UUID) -> Usuario? {
        usuarios.first { $0.id == id }
    }

    func agendamento(id: UUID) -> Agendamento? {
        agendamentos.first { $0.id == id }
    }

    func agendamentos(doInterprete id: UUID) -> [Agendamento] {
        agendamentos.filter { $0.interpreteID == id && !agendamentosOcultos.contains($0.id) }
            .sorted { $0.inicio < $1.inicio }
    }

    func agendamentos(doContratante id: UUID) -> [Agendamento] {
        agendamentos.filter { $0.contratanteID == id && !agendamentosOcultos.contains($0.id) }
            .sorted { $0.inicio < $1.inicio }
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
        pedirSincronia()
    }

    func entrar(email: String, senha: String) throws {
        let alvo = Self.normalizar(email)
        let hash = Self.gerarHash(senha)
        guard let usuario = usuarios.first(where: {
            $0.email == alvo && !$0.senhaHash.isEmpty && $0.senhaHash == hash
        }) else {
            if usuarios.contains(where: { $0.email == alvo && $0.senhaHash.isEmpty && $0.provedor == nil && !Self.ehExemplo($0) }) {
                throw ErroApp.contaDeOutroAparelho
            }
            throw ErroApp.credenciaisInvalidas
        }
        usuarioAtual = usuario
        salvar()
    }

    // Devolve true se já existia uma conta ligada a esse login social (e entra nela).
    // Devolve false se a conta ainda não existe (a pessoa precisa fazer o cadastro).
    func entrarComSocial(_ conta: ContaSocial) throws -> Bool {
        if let existente = usuarios.first(where: { $0.provedor == conta.provedor && $0.provedorID == conta.id }) {
            usuarioAtual = existente
            salvar()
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
        salvar()
    }

    // Apaga a conta de vez: perfil, foto, agendamentos e a senha lembrada.
    // Primeiro apaga na nuvem; se não der (sem internet), nada é apagado e a conta continua.
    @MainActor
    func excluirContaAtual() async -> Bool {
        guard let usuario = usuarioAtual else { return false }

        if let nuvem {
            // Espera uma sincronização em andamento terminar, para ela não recriar a conta.
            while sincronizando { try? await Task.sleep(for: .milliseconds(200)) }
            sincronizando = true
            defer { sincronizando = false }

            let pedidosDaPessoa = agendamentos.filter { $0.contratanteID == usuario.id }.map(\.id)
            let respostasDaPessoa = agendamentos.filter { $0.interpreteID == usuario.id }.map(\.id)
            let apagou = await nuvem.excluirConta(usuarioID: usuario.id,
                                                  pedidos: pedidosDaPessoa,
                                                  respostas: respostasDaPessoa)
            guard apagou else { return false }
        }

        try? FileManager.default.removeItem(at: arquivoDaFoto(usuario.id))
        try? FileManager.default.removeItem(at: arquivoDoAnexo(usuario.id))
        if Chaveiro.ler()?.email == usuario.email { Chaveiro.apagar() }

        agendamentos.removeAll { $0.contratanteID == usuario.id || $0.interpreteID == usuario.id }
        trabalhos.removeAll { $0.donoID == usuario.id }
        usuarios.removeAll { $0.id == usuario.id }
        perfisPendentes.remove(usuario.id)
        usuarioAtual = nil
        salvar()
        return true
    }

    func atualizarUsuarioAtual(_ alteracao: (inout Usuario) -> Void) {
        guard var usuario = usuarioAtual,
              let indice = usuarios.firstIndex(where: { $0.id == usuario.id }) else { return }
        alteracao(&usuario)
        usuarios[indice] = usuario
        usuarioAtual = usuario
        perfisPendentes.insert(usuario.id)
        salvar()
        pedirSincronia()
    }

    // MARK: - Anexo do portfólio (arquivo opcional: PDF, imagem etc.)

    private static let limiteDoAnexo = 10 * 1024 * 1024   // 10 MB

    private var pastaDosAnexos: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("anexos", isDirectory: true)
    }

    private func arquivoDoAnexo(_ id: UUID) -> URL {
        pastaDosAnexos.appendingPathComponent("\(id.uuidString).arquivo")
    }

    // Guarda o arquivo escolhido pela pessoa. Devolve um texto de erro, ou nil se deu certo.
    func anexarArquivoDoUsuarioAtual(_ origem: URL) -> String? {
        guard let usuario = usuarioAtual else { return nil }
        let acesso = origem.startAccessingSecurityScopedResource()
        defer { if acesso { origem.stopAccessingSecurityScopedResource() } }
        guard let dados = try? Data(contentsOf: origem) else { return "Não foi possível ler o arquivo." }
        guard dados.count <= Self.limiteDoAnexo else { return "O arquivo é grande demais. O máximo é 10 MB." }
        try? FileManager.default.createDirectory(at: pastaDosAnexos, withIntermediateDirectories: true)
        guard (try? dados.write(to: arquivoDoAnexo(usuario.id))) != nil else { return "Não foi possível guardar o arquivo." }
        let nome = origem.lastPathComponent
        atualizarUsuarioAtual {
            $0.anexoNome = nome
            $0.anexoVersao = abs($0.anexoVersao ?? 0) + 1
        }
        return nil
    }

    // Tira o anexo. A versão fica negativa (sem arquivo), mas nunca volta a um número já usado.
    func removerAnexoDoUsuarioAtual() {
        guard let usuario = usuarioAtual, usuario.temAnexo else { return }
        try? FileManager.default.removeItem(at: arquivoDoAnexo(usuario.id))
        atualizarUsuarioAtual {
            $0.anexoNome = nil
            $0.anexoVersao = -abs($0.anexoVersao ?? 0)
        }
    }

    // Cópia temporária com o nome original, pronta para abrir na pré-visualização.
    func urlDoAnexo(de usuario: Usuario) -> URL? {
        guard usuario.temAnexo, let dados = try? Data(contentsOf: arquivoDoAnexo(usuario.id)) else { return nil }
        let pasta = FileManager.default.temporaryDirectory.appendingPathComponent("anexo-\(usuario.id.uuidString)", isDirectory: true)
        try? FileManager.default.removeItem(at: pasta)
        try? FileManager.default.createDirectory(at: pasta, withIntermediateDirectories: true)
        let nome = (usuario.anexoNome ?? "").isEmpty ? "anexo" : usuario.anexoNome!
        let destino = pasta.appendingPathComponent(nome)
        guard (try? dados.write(to: destino)) != nil else { return nil }
        return destino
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
        atualizarUsuarioAtual { $0.fotoVersao = abs($0.fotoVersao) + 1 }
    }

    // Tira a foto do perfil. A versão fica negativa (sem foto), mas nunca volta a um número já usado,
    // assim uma foto nova depois sempre é baixada pelos outros aparelhos.
    func removerFotoDoUsuarioAtual() {
        guard let usuario = usuarioAtual, usuario.fotoVersao > 0 else { return }
        try? FileManager.default.removeItem(at: arquivoDaFoto(usuario.id))
        atualizarUsuarioAtual { $0.fotoVersao = -abs($0.fotoVersao) }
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
        pedirSincronia()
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
        pedirSincronia()
    }

    // O intérprete pode cancelar um agendamento que já aceitou (por exemplo, se depois de
    // conversar no WhatsApp ele não concordar com o combinado). O horário volta a ficar livre
    // e o contato dele deixa de aparecer para o solicitante.
    // O solicitante também pode cancelar o que pediu (enquanto está pendente ou aceito).
    func cancelarAgendamento(id: UUID) {
        guard let atual = usuarioAtual,
              let indice = agendamentos.firstIndex(where: { $0.id == id }) else { return }
        let agendamento = agendamentos[indice]
        let podeComoInterprete = agendamento.interpreteID == atual.id && agendamento.status == .aceito
        let podeComoSolicitante = agendamento.contratanteID == atual.id
            && (agendamento.status == .pendente || agendamento.status == .aceito)
        guard podeComoInterprete || podeComoSolicitante else { return }
        agendamentos[indice].status = .cancelado
        salvar()
        pedirSincronia()
    }

    // Tira da lista um agendamento cancelado ou recusado (arrastar o cartão e tocar em "Apagar").
    // Só some da lista deste aparelho; o outro lado continua vendo a situação dele.
    func apagarAgendamentoDaLista(id: UUID) {
        guard let atual = usuarioAtual,
              let agendamento = agendamentos.first(where: { $0.id == id }),
              agendamento.contratanteID == atual.id || agendamento.interpreteID == atual.id,
              agendamento.status == .cancelado || agendamento.status == .recusado else { return }
        agendamentosOcultos.insert(id)
        salvar()
    }

    // MARK: - Nuvem (CloudKit)

    // Pede uma sincronização logo (depois de cadastrar, pedir ou responder).
    func pedirSincronia() {
        guard nuvem != nil else { return }
        Task { await sincronizar() }
    }

    // 1) baixa tudo da nuvem e junta com o que há no aparelho;
    // 2) envia o que só existe aqui. Repetida a cada poucos segundos pela RaizView.
    @MainActor
    func sincronizar() async {
        guard let nuvem, !sincronizando else { return }
        sincronizando = true
        defer { sincronizando = false }

        do {
            #if DEBUG
            // Só nos testes pelo Xcode: cria os tipos de registro no CloudKit (uma vez).
            if !UserDefaults.standard.bool(forKey: "ponte.esquema.criado2") {
                if await nuvem.prepararEsquema() {
                    UserDefaults.standard.set(true, forKey: "ponte.esquema.criado2")
                }
            }
            #endif

            let remoto = try await nuvem.baixarTudo()

            // Fotos novas ou trocadas.
            var fotosBaixadas: [UUID: Data] = [:]
            var fotosFaltando: Set<UUID> = []
            for u in remoto.usuarios where u.fotoVersao > 0 && !perfisPendentes.contains(u.id) {
                let versaoLocal = usuarios.first(where: { $0.id == u.id })?.fotoVersao
                let temArquivo = FileManager.default.fileExists(atPath: arquivoDaFoto(u.id).path)
                guard versaoLocal != u.fotoVersao || !temArquivo else { continue }
                if let dados = await nuvem.baixarFoto(de: u.id) {
                    fotosBaixadas[u.id] = dados
                } else {
                    fotosFaltando.insert(u.id)
                }
            }

            // Anexos novos ou trocados.
            var anexosBaixados: [UUID: Data] = [:]
            var anexosFaltando: Set<UUID> = []
            for u in remoto.usuarios where u.temAnexo && !perfisPendentes.contains(u.id) {
                let versaoLocal = usuarios.first(where: { $0.id == u.id })?.anexoVersao
                let temArquivo = FileManager.default.fileExists(atPath: arquivoDoAnexo(u.id).path)
                guard versaoLocal != u.anexoVersao || !temArquivo else { continue }
                if let dados = await nuvem.baixarAnexo(de: u.id) {
                    anexosBaixados[u.id] = dados
                } else {
                    anexosFaltando.insert(u.id)
                }
            }

            // Usuários (a senha nunca vai para a nuvem, então mantemos a do aparelho).
            for var remotoUsuario in remoto.usuarios {
                if perfisPendentes.contains(remotoUsuario.id) { continue }
                let indice = usuarios.firstIndex(where: { $0.id == remotoUsuario.id })
                if let dados = fotosBaixadas[remotoUsuario.id] {
                    guardarFoto(dados, de: remotoUsuario.id)
                } else if remotoUsuario.fotoVersao <= 0 {
                    try? FileManager.default.removeItem(at: arquivoDaFoto(remotoUsuario.id))
                } else if fotosFaltando.contains(remotoUsuario.id) {
                    remotoUsuario.fotoVersao = indice.map { usuarios[$0].fotoVersao } ?? 0
                }
                if let dados = anexosBaixados[remotoUsuario.id] {
                    guardarAnexo(dados, de: remotoUsuario.id)
                } else if !remotoUsuario.temAnexo {
                    try? FileManager.default.removeItem(at: arquivoDoAnexo(remotoUsuario.id))
                } else if anexosFaltando.contains(remotoUsuario.id) {
                    remotoUsuario.anexoVersao = indice.flatMap { usuarios[$0].anexoVersao }
                    remotoUsuario.anexoNome = indice.flatMap { usuarios[$0].anexoNome }
                }
                if let indice {
                    remotoUsuario.senhaHash = usuarios[indice].senhaHash
                    if usuarios[indice] != remotoUsuario { usuarios[indice] = remotoUsuario }
                } else {
                    usuarios.append(remotoUsuario)
                }
            }
            if let id = usuarioAtual?.id,
               let atualizado = usuarios.first(where: { $0.id == id }),
               atualizado != usuarioAtual {
                usuarioAtual = atualizado
            }

            // Pedidos e respostas (pedidos de contas que foram excluídas são ignorados).
            let idsDasContas = Set(usuarios.map(\.id))
            func contasExistem(_ a: Agendamento) -> Bool {
                idsDasContas.contains(a.interpreteID) && idsDasContas.contains(a.contratanteID)
            }
            agendamentos.removeAll { !contasExistem($0) }
            for var pedido in remoto.agendamentos where contasExistem(pedido) {
                let resposta = remoto.respostas[pedido.id]
                if let i = agendamentos.firstIndex(where: { $0.id == pedido.id }) {
                    // A resposta vale para quem está aguardando; e um cancelamento vale para quem já tinha aceitado.
                    if let resposta,
                       agendamentos[i].status == .pendente || (agendamentos[i].status == .aceito && resposta == .cancelado) {
                        agendamentos[i].status = resposta
                    }
                } else {
                    if let resposta { pedido.status = resposta }
                    agendamentos.append(pedido)
                }
            }

            salvar()

            // Envia o que só existe neste aparelho.
            var tudoEnviado = true

            let idsDosUsuarios = Set(remoto.usuarios.map(\.id))
            let perfisParaEnviar = usuarios.filter {
                perfisPendentes.contains($0.id) || (!Self.ehExemplo($0) && !idsDosUsuarios.contains($0.id))
            }
            for perfil in perfisParaEnviar {
                if await nuvem.salvar(usuario: perfil, arquivoDaFoto: arquivoDaFoto(perfil.id),
                                      arquivoDoAnexo: arquivoDoAnexo(perfil.id)) {
                    // Se o perfil mudou durante o envio, continua pendente.
                    if usuarios.first(where: { $0.id == perfil.id }) == perfil { perfisPendentes.remove(perfil.id) }
                } else {
                    tudoEnviado = false
                }
            }

            let idsDosPedidos = Set(remoto.agendamentos.map(\.id))
            for pedido in agendamentos where !idsDosPedidos.contains(pedido.id) {
                if !(await nuvem.salvar(agendamento: pedido)) { tudoEnviado = false }
            }
            // Só o intérprete do agendamento grava a resposta (aceitar, recusar ou cancelar).
            for pedido in agendamentos
            where pedido.status != .pendente && pedido.interpreteID == usuarioAtual?.id
                && remoto.respostas[pedido.id] != pedido.status {
                if !(await nuvem.salvarResposta(agendamentoID: pedido.id, status: pedido.status)) {
                    tudoEnviado = false
                }
            }

            // O solicitante grava o próprio cancelamento (se foi o intérprete que cancelou, a nuvem já tem).
            for pedido in agendamentos
            where pedido.status == .cancelado && pedido.contratanteID == usuarioAtual?.id
                && remoto.respostas[pedido.id] != .cancelado {
                if !(await nuvem.salvarCancelamento(agendamentoID: pedido.id)) {
                    tudoEnviado = false
                }
            }

            salvar()

            if tudoEnviado {
                falhasSeguidas = 0
                mostrarAviso(nil)
            } else {
                falhasSeguidas += 1
                if falhasSeguidas >= 2 { mostrarAviso(await nuvem.motivoDaFalhaAoGravar()) }
            }
        } catch {
            // Cancelamento não é falha de verdade: tenta de novo na próxima rodada, sem avisar.
            if error is CancellationError || (error as? CKError)?.code == .operationCancelled
                || (error as? URLError)?.code == .cancelled { return }
            print("Nuvem: erro ao sincronizar:", error)
            falhasSeguidas += 1
            if falhasSeguidas >= 2 { mostrarAviso(Nuvem.mensagem(para: error)) }
        }
    }

    private func mostrarAviso(_ texto: String?) {
        if avisoNuvem != texto { avisoNuvem = texto }
    }

    private func guardarAnexo(_ dados: Data, de id: UUID) {
        try? FileManager.default.createDirectory(at: pastaDosAnexos, withIntermediateDirectories: true)
        try? dados.write(to: arquivoDoAnexo(id))
    }

    private func guardarFoto(_ dados: Data, de id: UUID) {
        try? FileManager.default.createDirectory(at: pastaDasFotos, withIntermediateDirectories: true)
        try? dados.write(to: arquivoDaFoto(id))
    }

    // MARK: - Armazenamento

    private struct Dados: Codable {
        var usuarios: [Usuario]
        var agendamentos: [Agendamento]
        var usuarioAtualID: UUID? = nil
        var trabalhos: [Trabalho]? = nil
        var perfisPendentes: [UUID]? = nil
        var ocultos: [UUID]? = nil
    }

    private func salvar() {
        guard persistir else { return }
        let dados = Dados(usuarios: usuarios, agendamentos: agendamentos,
                      usuarioAtualID: usuarioAtual?.id, trabalhos: trabalhos, perfisPendentes: Array(perfisPendentes),
                      ocultos: Array(agendamentosOcultos))
        if let json = try? JSONEncoder().encode(dados) {
            UserDefaults.standard.set(json, forKey: chave)
        }
    }

    private func carregar() {
        guard let json = UserDefaults.standard.data(forKey: chave),
              let dados = try? JSONDecoder().decode(Dados.self, from: json) else { return }
        usuarios = dados.usuarios
        agendamentos = dados.agendamentos
        trabalhos = dados.trabalhos ?? []
        perfisPendentes = Set(dados.perfisPendentes ?? [])
        agendamentosOcultos = Set(dados.ocultos ?? [])
        if let id = dados.usuarioAtualID {
            usuarioAtual = usuarios.first { $0.id == id }
        }
    }

    // Intérpretes de exemplo, para a lista não ficar vazia no primeiro teste.
    // Eles não têm senha, então ninguém consegue entrar com essas contas.
    private func semearInterpretesDeExemplo() {
        usuarios = [
            Usuario(papel: .interprete, nome: "Júlia Andrade", email: "julia.andrade@exemplo.com", senhaHash: "",
                    telefone: "(00) 91111-1111", cidade: "Sua cidade", linguas: "Libras",
                    formacao: "Letras-Libras, 2022", redesSociais: "@julia.libras",
                    areasDeAtuacao: "Cultura e arte",
                    resumo: "Intérprete de Libras com experiência em teatro, museus e shows."),
            Usuario(papel: .interprete, nome: "Rafael Lima", email: "rafael.lima@exemplo.com", senhaHash: "",
                    telefone: "(00) 92222-2222", cidade: "Sua cidade", linguas: "Libras",
                    formacao: "Prolibras", redesSociais: "linkedin.com/in/rafaellima",
                    areasDeAtuacao: "Governo, Eventos",
                    resumo: "Atuo em eventos, audiências e conferências."),
            Usuario(papel: .interprete, nome: "Camila Duarte", email: "camila.duarte@exemplo.com", senhaHash: "",
                    telefone: "(00) 93333-3333", cidade: "Sua cidade", linguas: "Inglês, Espanhol",
                    formacao: "Bacharelado em Letras", redesSociais: "@camila.interprete",
                    areasDeAtuacao: "Saúde, Educação",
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
