import SwiftUI

// Pedido que acabou de ser enviado (usado para abrir o sheet de confirmação).
private struct PedidoEnviado: Identifiable {
    let id: UUID
}

private enum OrdemDosInterpretes: String, CaseIterable {
    case disponibilidade = "Disponíveis primeiro"
    case nome = "Nome (A a Z)"
}

// Aba "Intérpretes" do contratante.
// Mostra todos os intérpretes da lista, com a situação de cada um (pelos horários),
// e um filtro para ordenar e filtrar.
// Esta tela também guarda a pilha de navegação do fluxo de agendamento:
// perfil do intérprete > data e horário > revisão > sheet de confirmação.
struct InterpretesDisponiveisView: View {
    let irParaInicio: () -> Void
    @Environment(AppStore.self) private var store
    @State private var caminho = NavigationPath()
    @State private var ordem: OrdemDosInterpretes = .disponibilidade
    @State private var soDisponiveis = false
    @State private var area: String? = nil
    @State private var enviado: PedidoEnviado?

    private var filtrosAtivos: Bool {
        soDisponiveis || area != nil || ordem != .disponibilidade
    }

    // Todas as áreas que aparecem nos perfis, sem repetir.
    private var areasDaLista: [String] {
        var todas: [String] = []
        for interprete in store.interpretesDisponiveis {
            for etiqueta in interprete.areasEmEtiquetas
            where !todas.contains(where: { $0.localizedCaseInsensitiveCompare(etiqueta) == .orderedSame }) {
                todas.append(etiqueta)
            }
        }
        return todas.sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
    }

    private func lista(em agora: Date) -> [Usuario] {
        var itens = store.interpretesDisponiveis
        if let area {
            itens = itens.filter { interprete in
                interprete.areasEmEtiquetas.contains { $0.localizedCaseInsensitiveCompare(area) == .orderedSame }
            }
        }
        if soDisponiveis {
            itens = itens.filter { store.estaDisponivel($0, em: agora) }
        }
        itens.sort { a, b in
            if ordem == .disponibilidade {
                let livreA = store.estaDisponivel(a, em: agora)
                let livreB = store.estaDisponivel(b, em: agora)
                if livreA != livreB { return livreA }
            }
            return a.nome.localizedCaseInsensitiveCompare(b.nome) == .orderedAscending
        }
        return itens
    }

    var body: some View {
        NavigationStack(path: $caminho) {
            // Atualiza a cada minuto, porque "disponível agora" muda com o relógio.
            TimelineView(.periodic(from: .now, by: 60)) { contexto in
                let itens = lista(em: contexto.date)

                ScrollView {
                    LazyVStack(spacing: 16) {
                        if itens.isEmpty {
                            ContentUnavailableView("Nenhum intérprete encontrado",
                                                   systemImage: "person.2",
                                                   description: Text(filtrosAtivos
                                                                     ? "Tente mudar o filtro."
                                                                     : "Volte mais tarde."))
                        }

                        ForEach(itens) { interprete in
                            NavigationLink(value: RotaAgendamento.perfilInterprete(interprete.id)) {
                                CartaoArea {
                                    HStack(alignment: .top, spacing: 14) {
                                        FotoDoUsuario(usuario: interprete, tamanho: 56)
                                        VStack(alignment: .leading, spacing: 8) {
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(interprete.nome).font(.headline)
                                                Text(interprete.linguas).foregroundStyle(Tema.textoSecundario)
                                            }
                                            AreasEDisponibilidade(interprete: interprete, agora: contexto.date)
                                        }
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(20)
                }
            }
            .fundoPonte()
            .navigationTitle("Intérpretes")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { menuDoFiltro }
            }
            .navigationDestination(for: RotaAgendamento.self) { rota in
                switch rota {
                case .perfilInterprete(let id):
                    PerfilInterpreteView(interpreteID: id)
                case .dataHorario(let id):
                    DataHorarioView(interpreteID: id, caminho: $caminho)
                case .revisao(let id, let inicio, let fim):
                    RevisaoView(interpreteID: id, inicio: inicio, fim: fim, caminho: $caminho,
                                aoEnviar: { enviado = PedidoEnviado(id: $0) })
                }
            }
            // Depois de enviar, abre um sheet; ao fechar, volta para "Agendamentos".
            .sheet(item: $enviado, onDismiss: voltarAoInicio) { pedido in
                AgendamentoConfirmadoView(agendamentoID: pedido.id, voltar: { enviado = nil })
                    .presentationDetents([.large])
                    .presentationBackground(Tema.fundo)
            }
        }
    }

    private var menuDoFiltro: some View {
        Menu {
            Picker("Ordenar por", selection: $ordem) {
                ForEach(OrdemDosInterpretes.allCases, id: \.self) { opcao in
                    Text(opcao.rawValue).tag(opcao)
                }
            }

            Toggle("Só quem está disponível agora", isOn: $soDisponiveis)

            if !areasDaLista.isEmpty {
                Picker("Área de atuação", selection: $area) {
                    Text("Todas as áreas").tag(String?.none)
                    ForEach(areasDaLista, id: \.self) { nome in
                        Text(nome).tag(String?.some(nome))
                    }
                }
            }

            if filtrosAtivos {
                Button(role: .destructive) {
                    ordem = .disponibilidade
                    soDisponiveis = false
                    area = nil
                } label: {
                    Label("Limpar filtros", systemImage: "xmark.circle")
                }
            }
        } label: {
            Image(systemName: filtrosAtivos
                  ? "line.3.horizontal.decrease.circle.fill"
                  : "line.3.horizontal.decrease.circle")
        }
        .accessibilityLabel("Filtro")
    }

    private func voltarAoInicio() {
        caminho = NavigationPath()
        irParaInicio()
    }
}

#Preview {
    InterpretesDisponiveisView(irParaInicio: {})
        .environment(PreviewDados.comContratante())
        .temaPonte()
}
