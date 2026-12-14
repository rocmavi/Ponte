import SwiftUI

// Tela principal: saudação, foto no canto e cartões.
// A foto abre o sheet "Conta" (Perfil e Configuração), para os dois tipos de usuário.
// Contratante: "Meus agendamentos". Intérprete: "Minhas solicitações".
struct TelaPrincipalView: View {
    let usuario: Usuario
    @Environment(AppStore.self) private var store
    @State private var mostrandoConta = false

    private var primeiroNome: String {
        usuario.nome.split(separator: " ").first.map(String.init) ?? usuario.nome
    }

    private var ehContratante: Bool { usuario.papel == .contratante }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Olá, \(primeiroNome)")
                            .font(.largeTitle.bold())
                        Text(ehContratante ? "Veja seus agendamentos" : "Veja suas solicitações")
                            .foregroundStyle(Tema.textoSecundario)
                    }
                    Spacer()
                    fotoDoCanto
                }

                if ehContratante {
                    cartoesDoContratante
                } else {
                    cartoesDoInterprete
                }
            }
            .padding(20)
        }
        .fundoPonte()
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $mostrandoConta) {
            ContaView(fechar: { mostrandoConta = false })
                .presentationBackground(Tema.fundo)
        }
    }

    // Tocar na foto abre o sheet "Conta".
    private var fotoDoCanto: some View {
        Button { mostrandoConta = true } label: {
            FotoDoUsuario(usuario: usuario, tamanho: 72)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Conta")
    }

    // MARK: - Contratante

    @ViewBuilder
    private var cartoesDoContratante: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Meus agendamentos").font(.headline)

            let agendamentos = store.agendamentos(doContratante: usuario.id)
            if agendamentos.isEmpty {
                CartaoArea {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Nenhum agendamento ainda").foregroundStyle(Tema.textoSecundario)
                        Text("Escolha um intérprete na aba Intérpretes.")
                            .font(.footnote)
                            .foregroundStyle(Tema.textoSecundario)
                    }
                }
            } else {
                ForEach(agendamentos) { agendamento in
                    // Tocar no cartão abre o perfil do intérprete (lá fica o contato).
                    // Cancelar e apagar ficam dentro da tela que abre.
                    NavigationLink {
                        PerfilInterpreteView(interpreteID: agendamento.interpreteID, comAgendar: false,
                                            agendamentoID: agendamento.id)
                    } label: {
                        cartaoDoAgendamento(agendamento)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func cartaoDoAgendamento(_ agendamento: Agendamento) -> some View {
        CartaoArea {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(store.usuario(id: agendamento.interpreteID)?.nome ?? "Intérprete")
                        .font(.headline)
                    Spacer()
                    EtiquetaDeStatus(status: agendamento.status)
                }
                Text(agendamento.inicio.textoDia).foregroundStyle(Tema.textoSecundario)
                Text(agendamento.textoPeriodo).foregroundStyle(Tema.textoSecundario)
                if !agendamento.local.isEmpty {
                    Text(agendamento.local).font(.footnote).foregroundStyle(Tema.textoSecundario)
                }
            }
        }
    }

    // MARK: - Intérprete

    // Solicitações recebidas: as que esperam resposta primeiro, depois por data.
    private var solicitacoes: [Agendamento] {
        store.agendamentos(doInterprete: usuario.id).sorted { a, b in
            let aPendente = a.status == .pendente
            let bPendente = b.status == .pendente
            if aPendente != bPendente { return aPendente }
            return a.inicio < b.inicio
        }
    }

    @ViewBuilder
    private var cartoesDoInterprete: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Minhas solicitações").font(.headline)

            if solicitacoes.isEmpty {
                CartaoArea {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Nenhuma solicitação ainda").foregroundStyle(Tema.textoSecundario)
                        Text("As solicitações dos solicitantes aparecem aqui.")
                            .font(.footnote)
                            .foregroundStyle(Tema.textoSecundario)
                    }
                }
            } else {
                ForEach(solicitacoes) { solicitacao in
                    // Tocar no cartão abre o perfil do solicitante, onde você aceita ou recusa.
                    // Cancelar e apagar ficam dentro da solicitação.
                    NavigationLink {
                        PerfilContratanteView(agendamento: solicitacao)
                    } label: {
                        cartaoDaSolicitacao(solicitacao)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func cartaoDaSolicitacao(_ solicitacao: Agendamento) -> some View {
        CartaoArea {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(store.usuario(id: solicitacao.contratanteID)?.nome ?? "Solicitante")
                        .font(.headline)
                    Spacer()
                    EtiquetaDeStatus(status: solicitacao.status)
                }
                Text(solicitacao.inicio.textoDia).foregroundStyle(Tema.textoSecundario)
                Text(solicitacao.textoPeriodo).foregroundStyle(Tema.textoSecundario)
                if !solicitacao.local.isEmpty {
                    Text(solicitacao.local).foregroundStyle(Tema.textoSecundario)
                }
                if !solicitacao.objetivo.isEmpty {
                    Text(solicitacao.objetivo)
                        .font(.footnote)
                        .foregroundStyle(Tema.textoSecundario)
                        .lineLimit(2)
                }
            }
        }
    }
}

#Preview("Contratante") {
    NavigationStack {
        TelaPrincipalView(usuario: PreviewDados.contratante)
    }
    .environment(PreviewDados.comContratante())
    .temaPonte()
}

#Preview("Intérprete") {
    NavigationStack {
        TelaPrincipalView(usuario: PreviewDados.interprete)
    }
    .environment(PreviewDados.comInterprete())
    .temaPonte()
}
