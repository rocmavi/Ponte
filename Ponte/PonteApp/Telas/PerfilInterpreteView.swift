import SwiftUI

// Perfil do intérprete visto pelo contratante.
// Telefone e redes sociais só aparecem depois que o intérprete aceitar um pedido.
struct PerfilInterpreteView: View {
    let interpreteID: UUID
    var comAgendar = true   // false quando o perfil abre pelo cartão de "Meus agendamentos"
    var agendamentoID: UUID? = nil   // o agendamento do cartão aberto (para cancelar ou apagar)
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var voltar
    @State private var confirmarCancelamento = false

    // Mensagem pronta do WhatsApp: usa o agendamento aceito com esse intérprete, se houver.
    private func textoDoWhatsApp(para interprete: Usuario) -> String {
        let meuNome = store.usuarioAtual?.nome ?? ""
        let aceito = store.usuarioAtual.flatMap { atual in
            store.agendamentos(doContratante: atual.id)
                .first { $0.interpreteID == interprete.id && $0.status == .aceito }
        }
        if let aceito {
            return aceito.textoParaOInterprete(nomeDoInterprete: interprete.nome, nomeDoContratante: meuNome)
        }
        return "Olá, \(interprete.nome)! Aqui é \(meuNome), pelo Ponte. Podemos conversar?"
    }

    // Cancelar (enquanto pendente ou aceito) e, depois de cancelado ou recusado, apagar da lista.
    @ViewBuilder
    private func acoesDoAgendamento(_ agendamento: Agendamento) -> some View {
        VStack(spacing: 10) {
            switch agendamento.status {
            case .pendente, .aceito:
                Button("Cancelar agendamento") { confirmarCancelamento = true }
                    .buttonStyle(PilulaPerigo())
            case .cancelado, .recusado:
                Text(agendamento.status == .cancelado ? "Este agendamento foi cancelado." : "Esta solicitação foi recusada.")
                    .font(.footnote)
                    .foregroundStyle(Tema.textoSecundario)
                Button("Apagar da lista") {
                    store.apagarAgendamentoDaLista(id: agendamento.id)
                    voltar()
                }
                .buttonStyle(PilulaPerigo())
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 32)
    }

    var body: some View {
        if let interprete = store.usuario(id: interpreteID) {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(spacing: 24) {
                        FotoDoUsuario(usuario: interprete, tamanho: 200)
                            .padding(.top, 16)

                        VStack(spacing: 0) {
                            LinhaInfo(titulo: "Nome", valor: interprete.nome)
                            LinhaInfo(titulo: "Sobre", valor: interprete.resumo)
                            LinhaInfo(titulo: "Línguas", valor: interprete.linguas)
                            LinhaInfo(titulo: "Formação", valor: interprete.formacao)
                            LinhaLink(titulo: "Portfólio", valor: interprete.portfolio ?? "")
                            LinhaAnexo(usuario: interprete)
                            // Áreas em etiquetas.
                            VStack(spacing: 0) {
                                HStack(alignment: .top, spacing: 16) {
                                    Text("Área de atuação")
                                        .frame(width: 110, alignment: .leading)
                                    AreasEDisponibilidade(interprete: interprete, comDisponibilidade: false)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                }
                                .padding(.vertical, 14)
                                Divider()
                            }
                            LinhaInfo(titulo: "Horários", valor: interprete.resumoDosHorarios)
                            // Disponibilidade fica junto dos horários, não da área de atuação.
                            VStack(spacing: 0) {
                                let livre = store.estaDisponivel(interprete)
                                HStack(alignment: .top, spacing: 16) {
                                    Text("Disponibilidade")
                                        .frame(width: 110, alignment: .leading)
                                    Etiqueta(texto: livre ? "Disponível agora" : "Indisponível agora",
                                             cor: livre ? Tema.sucesso : Color.secondary)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                }
                                .padding(.vertical, 14)
                                Divider()
                            }
                            LinhaInfo(titulo: "Cidade", valor: interprete.cidade)

                            if store.podeVerContatoDoInterprete(interprete) {
                                LinhaWhatsApp(titulo: "Telefone", telefone: interprete.telefone,
                                              mensagem: textoDoWhatsApp(para: interprete))
                                LinhaInfo(titulo: "Redes sociais", valor: interprete.redesSociais)
                            } else {
                                Text("O telefone e as redes sociais aparecem depois que o intérprete aceitar sua solicitação.")
                                    .font(.footnote)
                                    .foregroundStyle(Tema.textoSecundario)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.top, 12)
                            }
                        }
                        .padding(.horizontal, 20)

                        if let agendamentoID, let agendamento = store.agendamento(id: agendamentoID) {
                            acoesDoAgendamento(agendamento)
                        }
                    }
                }
            }
            .fundoPonte()
            .alert("Cancelar este agendamento?", isPresented: $confirmarCancelamento) {
                Button("Cancelar agendamento", role: .destructive) {
                    if let agendamentoID { store.cancelarAgendamento(id: agendamentoID) }
                }
                Button("Voltar", role: .cancel) {}
            } message: {
                Text("O horário volta a ficar livre e o intérprete será avisado.")
            }
            .navigationTitle(interprete.nome)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(.hidden, for: .tabBar)
            .toolbar {
                // Agendar fica no topo, ao lado do nome.
                if comAgendar {
                    ToolbarItem(placement: .topBarTrailing) {
                        NavigationLink(value: RotaAgendamento.dataHorario(interprete.id)) {
                            Image(systemName: "calendar.badge.plus")
                        }
                        .accessibilityLabel("Escolher data e horário")
                    }
                }
            }
        } else {
            ContentUnavailableView("Intérprete não encontrado", systemImage: "person.slash")
        }
    }
}

#Preview {
    let loja = PreviewDados.comContratante()
    NavigationStack { PerfilInterpreteView(interpreteID: PreviewDados.interprete.id) }
        .environment(loja)
        .temaPonte()
}
