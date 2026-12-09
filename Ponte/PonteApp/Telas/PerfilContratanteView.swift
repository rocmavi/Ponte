import SwiftUI

// Pedido e perfil do contratante, vistos pelo intérprete.
// Telefone e e-mail só aparecem depois que o intérprete aceita.
struct PerfilContratanteView: View {
    let agendamento: Agendamento
    @Environment(AppStore.self) private var store

    @State private var confirmarRecusa = false
    @State private var abrirChat = false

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
                            LinhaInfo(titulo: "Nome:", valor: contratante.nome)
                            LinhaInfo(titulo: "Sobre:", valor: contratante.resumo)
                            LinhaInfo(titulo: "Tipo:", valor: contratante.tipoContratante)
                            LinhaInfo(titulo: "Organização:", valor: contratante.organizacao)
                            LinhaInfo(titulo: "Cidade:", valor: contratante.cidade)
                            LinhaInfo(titulo: "Dia:", valor: atual.inicio.textoDia)
                            LinhaInfo(titulo: "Horário:", valor: atual.textoPeriodo)
                            LinhaInfo(titulo: "Local:", valor: atual.local)
                            LinhaInfo(titulo: "Objetivo:", valor: atual.objetivo)

                            if atual.status == .aceito {
                                LinhaInfo(titulo: "Telefone:", valor: contratante.telefone)
                                LinhaInfo(titulo: "E-mail:", valor: contratante.email)
                            } else {
                                Text("O telefone e o e-mail aparecem depois que você aceitar o pedido.")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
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
                    }
                }

                rodape(atual)
            }
            .navigationTitle("Pedido")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(isPresented: $abrirChat) {
                ChatView(agendamentoID: atual.id)
            }
            .confirmationDialog("Recusar este pedido?", isPresented: $confirmarRecusa, titleVisibility: .visible) {
                Button("Recusar pedido", role: .destructive) {
                    store.responderAgendamento(id: atual.id, aceitar: false)
                }
                Button("Cancelar", role: .cancel) {}
            } message: {
                Text("A decisão não pode ser desfeita.")
            }
        } else {
            ContentUnavailableView("Contratante não encontrado", systemImage: "person.slash")
        }
    }

    @ViewBuilder
    private func rodape(_ atual: Agendamento) -> some View {
        VStack(spacing: 10) {
            switch atual.status {
            case .pendente:
                Button("Aceitar pedido") {
                    store.responderAgendamento(id: atual.id, aceitar: true)
                    abrirChat = true   // depois de aceitar, vai direto para a conversa
                }
                .buttonStyle(PilulaPrincipal())

                Button("Recusar", role: .destructive) { confirmarRecusa = true }
                    .padding(.vertical, 6)
            case .aceito:
                Button("Abrir conversa") { abrirChat = true }
                    .buttonStyle(PilulaPrincipal())
            case .recusado:
                Text("Você recusou este pedido.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 12)
    }
}

#Preview {
    let loja = PreviewDados.comInterprete()
    NavigationStack { PerfilContratanteView(agendamento: loja.agendamentos[0]) }
        .environment(loja)
        .temaPonte()
}
