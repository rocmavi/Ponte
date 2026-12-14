import SwiftUI

// Tela principal: saudação, foto no canto e cartões.
// A foto abre o sheet "Conta" (Perfil e Configuração), para os dois tipos de usuário.
// Contratante: "Meus agendamentos". Intérprete: "Minhas solicitações".
struct TelaPrincipalView: View {
    let usuario: Usuario
    @Environment(AppStore.self) private var store
    @State private var mostrandoConta = false
    @State private var cancelandoID: UUID?   // agendamento esperando a confirmação do cancelamento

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
        .alert("Cancelar este agendamento?",
               isPresented: Binding(get: { cancelandoID != nil },
                                    set: { if !$0 { cancelandoID = nil } })) {
            Button("Cancelar agendamento", role: .destructive) {
                if let id = cancelandoID { store.cancelarAgendamento(id: id) }
                cancelandoID = nil
            }
            Button("Voltar", role: .cancel) { cancelandoID = nil }
        } message: {
            Text("O horário volta a ficar livre e o solicitante será avisado. Seu contato deixa de aparecer para ele.")
        }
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

    // Só dá para apagar da lista o que já terminou: cancelado ou recusado.
    private func podeApagar(_ agendamento: Agendamento) -> Bool {
        agendamento.status == .cancelado || agendamento.status == .recusado
    }

    private func apagar(_ agendamento: Agendamento) {
        withAnimation { store.apagarAgendamentoDaLista(id: agendamento.id) }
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
                    // Cancelado ou recusado: arrastar o cartão mostra "Apagar".
                    LinhaDeslizavel(rotulo: "Apagar", simbolo: "trash",
                                    ativo: podeApagar(agendamento),
                                    acao: { apagar(agendamento) }) {
                        NavigationLink {
                            PerfilInterpreteView(interpreteID: agendamento.interpreteID, comAgendar: false)
                        } label: {
                            cartaoDoAgendamento(agendamento)
                        }
                        .buttonStyle(.plain)
                    }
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
                    // Nos agendamentos aceitos, arrastar o cartão para o lado mostra "Cancelar".
                    // Aceito: arrastar mostra "Cancelar". Cancelado ou recusado: mostra "Apagar".
                    LinhaDeslizavel(rotulo: podeApagar(solicitacao) ? "Apagar" : "Cancelar",
                                    simbolo: podeApagar(solicitacao) ? "trash" : "calendar.badge.minus",
                                    ativo: solicitacao.status == .aceito || podeApagar(solicitacao),
                                    acao: {
                                        if podeApagar(solicitacao) {
                                            apagar(solicitacao)
                                        } else {
                                            cancelandoID = solicitacao.id
                                        }
                                    }) {
                        NavigationLink {
                            PerfilContratanteView(agendamento: solicitacao)
                        } label: {
                            cartaoDaSolicitacao(solicitacao)
                        }
                        .buttonStyle(.plain)
                    }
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

// Cartão que desliza para o lado e mostra um botão vermelho (como as ações de deslizar do iPhone).
// Só desliza quando "ativo" é verdadeiro.
struct LinhaDeslizavel<Conteudo: View>: View {
    let rotulo: String
    let simbolo: String
    var ativo = true
    let acao: () -> Void
    @ViewBuilder let conteudo: () -> Conteudo

    @State private var deslocamento: CGFloat = 0
    @State private var aberto = false
    private let largura: CGFloat = 140

    private func fechar() {
        withAnimation(.snappy) {
            deslocamento = 0
            aberto = false
        }
    }

    var body: some View {
        ZStack(alignment: .trailing) {
            if ativo {
                Button {
                    fechar()
                    acao()
                } label: {
                    Label(rotulo, systemImage: simbolo)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .frame(width: largura - 16, height: 56)
                        .background(Capsule().fill(Color.red))
                }
                .buttonStyle(.plain)
                .opacity(min(1, -deslocamento / 60))
                .accessibilityHidden(!aberto)
            }

            conteudo()
                .offset(x: deslocamento)
                .allowsHitTesting(!aberto)
                .overlay {
                    if aberto {
                        Color.clear
                            .contentShape(Rectangle())
                            .offset(x: deslocamento)
                            .onTapGesture { fechar() }
                    }
                }
                .simultaneousGesture(
                    DragGesture(minimumDistance: 20)
                        .onChanged { valor in
                            guard ativo, abs(valor.translation.width) > abs(valor.translation.height) else { return }
                            let base: CGFloat = aberto ? -largura : 0
                            deslocamento = min(0, max(-largura - 20, base + valor.translation.width))
                        }
                        .onEnded { _ in
                            guard ativo else { return }
                            withAnimation(.snappy) {
                                aberto = deslocamento < -largura / 2
                                deslocamento = aberto ? -largura : 0
                            }
                        }
                )
        }
    }
}
