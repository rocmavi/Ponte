import Foundation
import CloudKit

// Resposta do intérprete a um pedido. É um registro separado porque, no banco público do
// CloudKit, só quem criou um registro pode alterá-lo: o pedido é do contratante e a resposta
// é do intérprete.
struct RespostaNaNuvem: Codable {
    var agendamentoID: UUID
    var aceito: Bool
    var cancelado: Bool? = nil   // novo: o intérprete cancelou depois de aceitar (registros antigos não têm)
}

// Tudo o que existe na nuvem (banco público do CloudKit).
struct DadosDaNuvem {
    var usuarios: [Usuario] = []
    var agendamentos: [Agendamento] = []
    var respostas: [UUID: StatusAgendamento] = [:]
}

// Conversa com o CloudKit. Cada registro guarda o modelo inteiro em um campo de texto "json",
// assim o esquema na nuvem fica pequeno e não quebra se o app ganhar campos novos.
final class Nuvem {
    private let banco = CKContainer.default().publicCloudDatabase
    private var ultimoErro = ""   // texto do último erro ao gravar (aparece na faixa laranja)

    private enum Tipo {
        static let usuario = "Usuario"
        static let agendamento = "Agendamento"
        static let resposta = "Resposta"
    }

    // MARK: - Leitura

    func baixarTudo() async throws -> DadosDaNuvem {
        var tudo = DadosDaNuvem()

        // A foto (campo "foto") não é baixada aqui, para a consulta ficar leve.
        for registro in try await buscar(Tipo.usuario) {
            if let usuario: Usuario = decodificar(registro) { tudo.usuarios.append(usuario) }
        }
        for registro in try await buscar(Tipo.agendamento) {
            if let agendamento: Agendamento = decodificar(registro) { tudo.agendamentos.append(agendamento) }
        }
        for registro in try await buscar(Tipo.resposta) {
            if let resposta: RespostaNaNuvem = decodificar(registro) {
                if resposta.cancelado == true {
                    tudo.respostas[resposta.agendamentoID] = .cancelado
                } else if tudo.respostas[resposta.agendamentoID] != .cancelado {
                    // Um cancelamento (de qualquer um dos lados) vale mais que aceitar ou recusar.
                    tudo.respostas[resposta.agendamentoID] = resposta.aceito ? .aceito : .recusado
                }
            }
        }
        return tudo
    }

    func baixarAnexo(de usuarioID: UUID) async -> Data? {
        let id = CKRecord.ID(recordName: usuarioID.uuidString)
        guard let registro = try? await banco.record(for: id),
              let arquivo = (registro["anexo"] as? CKAsset)?.fileURL else { return nil }
        return try? Data(contentsOf: arquivo)
    }

    func baixarFoto(de usuarioID: UUID) async -> Data? {
        let id = CKRecord.ID(recordName: usuarioID.uuidString)
        guard let registro = try? await banco.record(for: id),
              let arquivo = (registro["foto"] as? CKAsset)?.fileURL else { return nil }
        return try? Data(contentsOf: arquivo)
    }

    // MARK: - Escrita (devolvem true quando deu certo)

    // Nunca enviamos a senha: ela fica só no aparelho onde a conta foi criada.
    func salvar(usuario: Usuario, arquivoDaFoto: URL?, arquivoDoAnexo: URL? = nil) async -> Bool {
        var copia = usuario
        copia.senhaHash = ""
        guard let registro = montar(Tipo.usuario, id: copia.id, valor: copia) else { return false }
        if let arquivo = arquivoDaFoto, usuario.fotoVersao > 0,
           FileManager.default.fileExists(atPath: arquivo.path) {
            registro["foto"] = CKAsset(fileURL: arquivo)
        } else if usuario.fotoVersao <= 0 {
            registro["foto"] = nil   // foto removida: apaga também da nuvem
        }
        // Anexo do portfólio: só mexe no campo quando a pessoa já usou o recurso (evita erro em quem nunca anexou).
        if let versao = usuario.anexoVersao {
            if versao > 0, let arquivo = arquivoDoAnexo, FileManager.default.fileExists(atPath: arquivo.path) {
                registro["anexo"] = CKAsset(fileURL: arquivo)
            } else if versao <= 0 {
                registro["anexo"] = nil
            }
        }
        return await gravar([registro])
    }

    func salvar(agendamento: Agendamento) async -> Bool {
        var novo = agendamento
        novo.status = .pendente   // o pedido nasce pendente; a resposta é outro registro
        guard let registro = montar(Tipo.agendamento, id: novo.id, valor: novo) else { return false }
        return await gravar([registro])
    }

    func salvarResposta(agendamentoID: UUID, status: StatusAgendamento) async -> Bool {
        // Cancelado conta como "aceito" que foi desfeito (aceito: true + cancelado: true).
        let resposta = RespostaNaNuvem(agendamentoID: agendamentoID,
                                       aceito: status == .aceito || status == .cancelado,
                                       cancelado: status == .cancelado)
        guard let registro = montar(Tipo.resposta, nome: "resposta-\(agendamentoID.uuidString)", valor: resposta) else { return false }
        return await gravar([registro])
    }

    // O solicitante cancela o próprio agendamento. É um registro dele (só quem criou pode gravar),
    // do mesmo tipo da resposta do intérprete, e vale como "cancelado".
    func salvarCancelamento(agendamentoID: UUID) async -> Bool {
        let resposta = RespostaNaNuvem(agendamentoID: agendamentoID, aceito: true, cancelado: true)
        guard let registro = montar(Tipo.resposta, nome: "cancelamento-\(agendamentoID.uuidString)", valor: resposta) else { return false }
        return await gravar([registro])
    }

    // Apaga da nuvem tudo o que a pessoa criou: perfil, pedidos que fez e respostas que deu. Devolve false se algo falhar (aí a conta não é apagada no aparelho).
    func excluirConta(usuarioID: UUID, pedidos: [UUID], respostas: [UUID]) async -> Bool {
        var nomes = [usuarioID.uuidString]
        nomes += pedidos.map(\.uuidString)
        nomes += pedidos.map { "cancelamento-\($0.uuidString)" }
        nomes += respostas.map { "resposta-\($0.uuidString)" }
        let ids = nomes.map { CKRecord.ID(recordName: $0) }

        do {
            // Em lotes, para não passar do limite de registros por pedido.
            var inicio = 0
            while inicio < ids.count {
                let lote = Array(ids[inicio..<min(inicio + 200, ids.count)])
                let resultado = try await banco.modifyRecords(saving: [], deleting: lote)
                for (_, apagado) in resultado.deleteResults {
                    // Registro que já não existe conta como apagado.
                    if case .failure(let erro) = apagado, (erro as? CKError)?.code != .unknownItem {
                        print("Nuvem: falha ao apagar:", erro)
                        ultimoErro = erro.localizedDescription
                        return false
                    }
                }
                inicio += 200
            }
            return true
        } catch {
            print("Nuvem: erro ao apagar:", error)
            ultimoErro = error.localizedDescription
            return false
        }
    }

    // MARK: - Esquema (só em testes pelo Xcode)

    // Cria um registro de cada tipo e apaga em seguida. Isso faz o CloudKit criar os tipos e
    // os campos no ambiente de desenvolvimento, sem precisar testar cada tela antes.
    func prepararEsquema() async -> Bool {
        let modelo = FileManager.default.temporaryDirectory.appendingPathComponent("modelo-foto.jpg")
        try? Data([0]).write(to: modelo)

        var registros: [CKRecord] = []
        for tipo in [Tipo.usuario, Tipo.agendamento, Tipo.resposta] {
            let registro = CKRecord(recordType: tipo, recordID: CKRecord.ID(recordName: "modelo-\(tipo)"))
            registro["json"] = "{}"
            if tipo == Tipo.usuario {
                registro["foto"] = CKAsset(fileURL: modelo)
                registro["anexo"] = CKAsset(fileURL: modelo)
            }
            registros.append(registro)
        }
        guard await gravar(registros) else { return false }
        _ = try? await banco.modifyRecords(saving: [], deleting: registros.map(\.recordID))
        return true
    }

    // Explica por que não foi possível enviar (normalmente: iPhone sem iCloud).
    func motivoDaFalhaAoGravar() async -> String {
        let status = try? await CKContainer.default().accountStatus()
        if status != .available {
            return "Entre no iCloud (Ajustes do iPhone) para sincronizar."
        }
        return "Não consegui enviar para a nuvem: \(ultimoErro)"
    }

    // MARK: - Ajudantes

    private func montar<T: Encodable>(_ tipo: String, id: UUID, valor: T) -> CKRecord? {
        montar(tipo, nome: id.uuidString, valor: valor)
    }

    private func montar<T: Encodable>(_ tipo: String, nome: String, valor: T) -> CKRecord? {
        guard let dados = try? JSONEncoder().encode(valor) else { return nil }
        let registro = CKRecord(recordType: tipo, recordID: CKRecord.ID(recordName: nome))
        registro["json"] = String(decoding: dados, as: UTF8.self)
        return registro
    }

    private func decodificar<T: Decodable>(_ registro: CKRecord) -> T? {
        guard let texto = registro["json"] as? String else { return nil }
        return try? JSONDecoder().decode(T.self, from: Data(texto.utf8))
    }

    // Busca todos os registros de um tipo. Se o tipo ainda não existe na nuvem, devolve vazio.
    private func buscar(_ tipo: String) async throws -> [CKRecord] {
        let consulta = CKQuery(recordType: tipo, predicate: NSPredicate(value: true))
        var saida: [CKRecord] = []
        do {
            var pagina = try await banco.records(matching: consulta, desiredKeys: ["json"], resultsLimit: 200)
            while true {
                for (_, resultado) in pagina.matchResults {
                    if case .success(let registro) = resultado { saida.append(registro) }
                }
                guard let cursor = pagina.queryCursor else { break }
                pagina = try await banco.records(continuingMatchFrom: cursor, desiredKeys: ["json"], resultsLimit: 200)
            }
        } catch let erro as CKError where erro.code == .unknownItem {
            return []
        }
        return saida
    }

    // Salva por cima do que já existe (se existir). Devolve false se algum registro falhar.
    private func gravar(_ registros: [CKRecord]) async -> Bool {
        guard !registros.isEmpty else { return true }
        do {
            let resultado = try await banco.modifyRecords(saving: registros, deleting: [], savePolicy: .allKeys)
            for (_, salvo) in resultado.saveResults {
                if case .failure(let erro) = salvo {
                    print("Nuvem: falha ao salvar:", erro)
                    ultimoErro = erro.localizedDescription
                    return false
                }
            }
            return true
        } catch {
            print("Nuvem: erro:", error)
            ultimoErro = error.localizedDescription
            return false
        }
    }

    // Texto curto para mostrar ao usuário quando a nuvem não responde.
    static func mensagem(para erro: Error) -> String {
        if let erro = erro as? CKError {
            switch erro.code {
            case .notAuthenticated:
                return "Entre no iCloud (Ajustes do iPhone) para sincronizar."
            case .networkUnavailable, .networkFailure:
                return "Sem internet. Os dados serão enviados quando voltar."
            case .permissionFailure:
                return "Sem permissão na nuvem. Confira as permissões no CloudKit."
            default:
                break
            }
        }
        return "Não consegui falar com a nuvem: \(erro.localizedDescription)"
    }
}
