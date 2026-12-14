import SwiftUI

private enum FiltroDaAgenda: String, CaseIterable {
    case proximos = "Próximos"
    case anteriores = "Anteriores"
}

// Um compromisso da agenda: solicitação aceita (entra sozinha) ou trabalho anotado pelo intérprete.
private struct ItemDaAgenda: Identifiable {
    let id: UUID
    let inicio: Date
    let fim: Date
    let titulo: String
    let local: String
    let solicitacao: Agendamento?
    let trabalho: Trabalho?
}

private struct DiaDaAgenda: Identifiable {
    let dia: Date
    let itens: [ItemDaAgenda]
    var id: Date { dia }
}

// Aba "Agenda" do intérprete.
// As solicitações que ele aceita aparecem aqui automaticamente.
// Ele também pode anotar os próprios trabalhos (botão +).
struct AgendaView: View {
    @Environment(AppStore.self) private var store
    @State private var filtro: FiltroDaAgenda = .proximos
    @State private var criando = false
    @State private var editando: Trabalho?

    private func itens(em agora: Date) -> [ItemDaAgenda] {
        guard let usuario = store.usuarioAtual else { return [] }

        var todos: [ItemDaAgenda] = store.agendamentos(doInterprete: usuario.id)
            .filter { $0.status == .aceito }
            .map { aceito in
                ItemDaAgenda(id: aceito.id, inicio: aceito.inicio, fim: aceito.fim,
                             titulo: store.usuario(id: aceito.contratanteID)?.nome ?? "Solicitante",
                             local: aceito.local, solicitacao: aceito, trabalho: nil)
            }
        todos += store.trabalhos(doInterprete: usuario.id).map { trabalho in
            ItemDaAgenda(id: trabalho.id, inicio: trabalho.inicio, fim: trabalho.fim,
                         titulo: trabalho.titulo, local: trabalho.local,
                         solicitacao: nil, trabalho: trabalho)
        }

        switch filtro {
        case .proximos: return todos.filter { $0.fim >= agora }
        case .anteriores: return todos.filter { $0.fim < agora }
        }
    }

    private func dias(de itens: [ItemDaAgenda]) -> [DiaDaAgenda] {
        let grupos = Dictionary(grouping: itens) { Calendar.current.startOfDay(for: $0.inicio) }
        let ordenados = grupos.keys.sorted { filtro == .proximos ? $0 < $1 : $0 > $1 }
        return ordenados.map { dia in
            DiaDaAgenda(dia: dia, itens: (grupos[dia] ?? []).sorted { $0.inicio < $1.inicio })
        }
    }

    var body: some View {
        NavigationStack {
            // Atualiza a cada minuto: o que já passou muda de "Próximos" para "Anteriores".
            TimelineView(.periodic(from: .now, by: 60)) { contexto in
                let grupos = dias(de: itens(em: contexto.date))

                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 16) {
                        cartaoDeHorarios(agora: contexto.date)

                        Picker("Mostrar", selection: $filtro) {
                            ForEach(FiltroDaAgenda.allCases, id: \.self) { opcao in
                                Text(opcao.rawValue).tag(opcao)
                            }
                        }
                        .pickerStyle(.segmented)

                        if grupos.isEmpty {
                            ContentUnavailableView(filtro == .proximos ? "Agenda vazia" : "Nada por aqui",
                                                   systemImage: "calendar",
                                                   description: Text(filtro == .proximos
                                                                     ? "As solicitações que você aceitar aparecem aqui. Toque em + para anotar um trabalho seu."
                                                                     : "Os compromissos que já passaram aparecem aqui."))
                        }

                        ForEach(grupos) { grupo in
                            Text(grupo.dia.textoDia)
                                .font(.headline)
                                .padding(.top, 4)
                            ForEach(grupo.itens) { item in
                                linha(item)
                            }
                        }
                    }
                    .padding(20)
                }
            }
            .fundoPonte()
            .navigationTitle("Agenda")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { criando = true } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Adicionar trabalho")
                }
            }
            .sheet(isPresented: $criando) {
                FormularioDeTrabalho(trabalho: nil, fechar: { criando = false })
            }
            .sheet(item: $editando) { trabalho in
                FormularioDeTrabalho(trabalho: trabalho, fechar: { editando = nil })
            }
        }
    }

    // Atalho para os dias e horários de atendimento (eles definem o "Disponível agora").
    private func cartaoDeHorarios(agora: Date) -> some View {
        NavigationLink {
            HorariosDisponiveisView()
        } label: {
            CartaoArea {
                if let usuario = store.usuarioAtual {
                    let livre = store.estaDisponivel(usuario, em: agora)
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Meus horários de atendimento").font(.headline)
                            Text(usuario.resumoDosHorarios)
                                .font(.footnote)
                                .foregroundStyle(Tema.textoSecundario)
                            Etiqueta(texto: livre ? "Disponível agora" : "Indisponível agora",
                                     cor: livre ? Tema.sucesso : Color.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.footnote)
                            .foregroundStyle(Tema.textoSecundario)
                    }
                }
            }
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func linha(_ item: ItemDaAgenda) -> some View {
        if let solicitacao = item.solicitacao {
            // Solicitação aceita: abre o perfil do contratante (com o contato).
            NavigationLink {
                PerfilContratanteView(agendamento: solicitacao)
            } label: {
                cartao(item)
            }
            .buttonStyle(.plain)
        } else if let trabalho = item.trabalho {
            // Trabalho próprio: abre para editar.
            Button { editando = trabalho } label: {
                cartao(item)
            }
            .buttonStyle(.plain)
        }
    }

    private func cartao(_ item: ItemDaAgenda) -> some View {
        CartaoArea {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(item.inicio.textoHora) às \(item.fim.textoHora)")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Tema.destaque)
                    Text(item.titulo).font(.headline)
                    if !item.local.isEmpty {
                        Text(item.local)
                            .font(.footnote)
                            .foregroundStyle(Tema.textoSecundario)
                    }
                }
                Spacer()
                Etiqueta(texto: item.solicitacao != nil ? "Solicitação aceita" : "Meu trabalho",
                         cor: item.solicitacao != nil ? Tema.sucesso : Tema.destaque)
            }
        }
    }
}

// Formulário para anotar (ou editar) um trabalho próprio.
struct FormularioDeTrabalho: View {
    let trabalho: Trabalho?   // nil = trabalho novo
    let fechar: () -> Void
    @Environment(AppStore.self) private var store

    @State private var titulo: String
    @State private var dia: Date
    @State private var inicio: Date
    @State private var fim: Date
    @State private var local: String
    @State private var observacao: String
    @State private var mensagemDeErro: String?
    @State private var confirmandoExclusao = false

    init(trabalho: Trabalho?, fechar: @escaping () -> Void) {
        self.trabalho = trabalho
        self.fechar = fechar
        let comeco = trabalho?.inicio ?? Date().addingTimeInterval(3600)
        _titulo = State(initialValue: trabalho?.titulo ?? "")
        _dia = State(initialValue: comeco)
        _inicio = State(initialValue: comeco)
        _fim = State(initialValue: trabalho?.fim ?? comeco.addingTimeInterval(3600))
        _local = State(initialValue: trabalho?.local ?? "")
        _observacao = State(initialValue: trabalho?.observacao ?? "")
    }

    // Junta o dia escolhido com a hora escolhida.
    private func combinar(dia: Date, hora: Date) -> Date {
        let calendario = Calendar.current
        let h = calendario.dateComponents([.hour, .minute], from: hora)
        return calendario.date(bySettingHour: h.hour ?? 0, minute: h.minute ?? 0, second: 0, of: dia) ?? dia
    }

    private var inicioCompleto: Date { combinar(dia: dia, hora: inicio) }
    private var fimCompleto: Date { combinar(dia: dia, hora: fim) }

    private var temConflito: Bool {
        guard let id = store.usuarioAtual?.id, fimCompleto > inicioCompleto else { return false }
        return store.temCompromisso(interprete: id, inicio: inicioCompleto, fim: fimCompleto,
                                    ignorando: trabalho?.id)
    }

    private var podeSalvar: Bool {
        !titulo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Título (ex.: Congresso de saúde)", text: $titulo)
                    DatePicker("Dia", selection: $dia, displayedComponents: .date)
                    DatePicker("Início", selection: $inicio, displayedComponents: .hourAndMinute)
                    DatePicker("Fim", selection: $fim, displayedComponents: .hourAndMinute)
                } footer: {
                    if temConflito {
                        Text("Você já tem algo marcado nesse horário.")
                            .foregroundStyle(Color.orange)
                    }
                }
                .listRowBackground(Tema.superficie)

                Section {
                    TextField("Local (opcional)", text: $local)
                    TextField("Observações (opcional)", text: $observacao, axis: .vertical)
                        .lineLimit(3...6)
                }
                .listRowBackground(Tema.superficie)

                if trabalho != nil {
                    Section {
                        Button("Excluir trabalho", role: .destructive) {
                            confirmandoExclusao = true
                        }
                    }
                    .listRowBackground(Tema.superficie)
                }
            }
            .scrollContentBackground(.hidden)
            .fundoPonte()
            .navigationTitle(trabalho == nil ? "Novo trabalho" : "Trabalho")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancelar", action: fechar)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Salvar", action: salvar)
                        .disabled(!podeSalvar)
                }
            }
            .alertaDeErro($mensagemDeErro)
            .alert("Excluir este trabalho?", isPresented: $confirmandoExclusao) {
                Button("Excluir", role: .destructive) {
                    if let trabalho { store.apagarTrabalho(id: trabalho.id) }
                    fechar()
                }
                Button("Cancelar", role: .cancel) {}
            }
        }
        .presentationBackground(Tema.fundo)
    }

    private func salvar() {
        guard let dono = store.usuarioAtual?.id else { return }
        var novo = trabalho ?? Trabalho(donoID: dono, titulo: "", inicio: inicioCompleto, fim: fimCompleto)
        novo.titulo = titulo.trimmingCharacters(in: .whitespacesAndNewlines)
        novo.inicio = inicioCompleto
        novo.fim = fimCompleto
        novo.local = local.trimmingCharacters(in: .whitespacesAndNewlines)
        novo.observacao = observacao.trimmingCharacters(in: .whitespacesAndNewlines)
        do {
            try store.salvarTrabalho(novo)
            fechar()
        } catch {
            mensagemDeErro = error.localizedDescription
        }
    }
}

#Preview("Agenda") {
    AgendaView()
        .environment(PreviewDados.comPedidoAceito())
        .temaPonte()
}

#Preview("Novo trabalho") {
    FormularioDeTrabalho(trabalho: nil, fechar: {})
        .environment(PreviewDados.comInterprete())
        .temaPonte()
}
