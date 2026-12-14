import SwiftUI

// Solicitação e perfil do contratante, vistos pelo intérprete.
// Telefone e e-mail só aparecem depois que o intérprete aceita.
struct PerfilContratanteView: View {
    let agendamento: Agendamento
    @Environment(AppStore.self) private var store

    @State private var confirmarRecusa = false
    @State private var confirmarCancelamento = false
    @State private var mostrandoAceite = false
    @Environment(\.dismiss) private var voltar

    var body: some View {
        // Sempre a versão mais nova do pedido (o status muda ao aceitar ou recusar).
        let atual = store.agendamento(id: agendamento.id) ?? agendamento

        if let contratante = store.usuario(id: atual.contratanteID) {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(spacing: 24) {
                        FotoDoUsuario(usuario: contratante, tamanho: 160)
                            .padding(.top, 16)

                        VStack(spacing: 0) {
                            LinhaInfo(titulo: "Nome", valor: contratante.nome)
                            LinhaInfo(titulo: "Sobre", valor: contratante.resumo)
                            LinhaInfo(titulo: "Tipo", valor: contratante.tipoContratante)
                            LinhaInfo(titulo: "Organização", valor: contratante.organizacao)
                            LinhaInfo(titulo: "Cidade", valor: contratante.cidade)
                            LinhaLink(titulo: "Portfólio", valor: contratante.portfolio ?? "")
                            LinhaAnexo(usuario: contratante)
                            LinhaInfo(titulo: "Dia", valor: atual.inicio.textoDia)
                            LinhaInfo(titulo: "Horário", valor: atual.textoPeriodo)
                            LinhaInfo(titulo: "Local", valor: atual.local)
                            LinhaInfo(titulo: "Objetivo", valor: atual.objetivo)

                            if atual.status == .aceito {
                                LinhaWhatsApp(titulo: "Telefone", telefone: contratante.telefone,
                                              mensagem: atual.textoParaOContratante(
                                                nomeDoContratante: contratante.nome,
                                                nomeDoInterprete: store.usuarioAtual?.nome ?? ""))
                                LinhaInfo(titulo: "E-mail", valor: contratante.email)
                                LinhaInfo(titulo: "Redes sociais", valor: contratante.redesSociais)
                            } else {
                                Text("O telefone, o e-mail e as redes sociais aparecem depois que você aceitar a solicitação.")
                                    .font(.footnote)
                                    .foregroundStyle(Tema.textoSecundario)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.top, 12)
                            }

                            HStack {
                                Text("Situação")
                                Spacer()
                                EtiquetaDeStatus(status: atual.status)
                            }
                            .padding(.vertical, 14)
                        }
                        .padding(.horizontal, 20)

                        // Ações rolam junto com a página (nada fixo embaixo).
                        rodape(atual, contratante: contratante)
                    }
                }
            }
            .fundoPonte()
            .navigationTitle(contratante.nome)
            .toolbar(.hidden, for: .tabBar)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                // Solicitação pendente: ícones no topo para recusar (X) ou aceitar (✓).
                if atual.status == .pendente {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button { confirmarRecusa = true } label: {
                            Image(systemName: "xmark")
                        }
                        .tint(.red)
                        .accessibilityLabel("Recusar solicitação")
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            store.responderAgendamento(id: atual.id, aceitar: true)
                            // Mostra a confirmação; o WhatsApp só abre se ela tocar no botão.
                            mostrandoAceite = true
                        } label: {
                            Image(systemName: "checkmark")
                        }
                        .accessibilityLabel("Aceitar solicitação")
                    }
                }
            }
            .alert("Cancelar este agendamento?", isPresented: $confirmarCancelamento) {
                Button("Cancelar agendamento", role: .destructive) {
                    store.cancelarAgendamento(id: atual.id)
                }
                Button("Voltar", role: .cancel) {}
            } message: {
                Text("O horário volta a ficar livre e o solicitante será avisado. Seu contato deixa de aparecer para ele.")
            }
            .sheet(isPresented: $mostrandoAceite) {
                SolicitacaoAceitaView(agendamentoID: atual.id, fechar: { mostrandoAceite = false })
                    .presentationDetents([.large])
                    .presentationBackground(Tema.fundo)
            }
            .confirmationDialog("Recusar esta solicitação?", isPresented: $confirmarRecusa, titleVisibility: .visible) {
                Button("Recusar solicitação", role: .destructive) {
                    store.responderAgendamento(id: atual.id, aceitar: false)
                }
                Button("Cancelar", role: .cancel) {}
            } message: {
                Text("A decisão não pode ser desfeita.")
            }
        } else {
            ContentUnavailableView("Solicitante não encontrado", systemImage: "person.slash")
        }
    }

    private func apagarDaLista(_ atual: Agendamento) -> some View {
        Button("Apagar da lista") {
            store.apagarAgendamentoDaLista(id: atual.id)
            voltar()
        }
        .buttonStyle(PilulaPerigo())
    }

    @ViewBuilder
    private func rodape(_ atual: Agendamento, contratante: Usuario) -> some View {
        let nomeDoInterprete = store.usuarioAtual?.nome ?? ""
        let texto = atual.textoParaOContratante(nomeDoContratante: contratante.nome,
                                                nomeDoInterprete: nomeDoInterprete)

        VStack(spacing: 10) {
            switch atual.status {
            case .pendente:
                // Aviso (não bloqueia): já existe algo marcado nesse horário na sua agenda.
                if let eu = store.usuarioAtual,
                   store.temCompromisso(interprete: eu.id, inicio: atual.inicio, fim: atual.fim,
                                        ignorando: atual.id) {
                    Label("Você já tem algo marcado nesse horário.", systemImage: "exclamationmark.triangle.fill")
                        .font(.footnote)
                        .foregroundStyle(Color.orange)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                Text("Use ✓ no topo para aceitar ou ✕ para recusar.")
                    .font(.footnote)
                    .foregroundStyle(Tema.textoSecundario)
                    .frame(maxWidth: .infinity, alignment: .leading)
            case .aceito:
                BotaoWhatsApp(telefone: contratante.telefone, mensagem: texto, comoPilula: true)
                Button("Cancelar agendamento") { confirmarCancelamento = true }
                    .buttonStyle(PilulaPerigo())
            case .cancelado:
                Text("Este agendamento foi cancelado.")
                    .font(.footnote)
                    .foregroundStyle(Tema.textoSecundario)
                apagarDaLista(atual)
            case .recusado:
                Text("Você recusou esta solicitação.")
                    .font(.footnote)
                    .foregroundStyle(Tema.textoSecundario)
                apagarDaLista(atual)
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 32)
    }
}

#Preview {
    let loja = PreviewDados.comInterprete()
    NavigationStack { PerfilContratanteView(agendamento: loja.agendamentos[0]) }
        .environment(loja)
        .temaPonte()
}
