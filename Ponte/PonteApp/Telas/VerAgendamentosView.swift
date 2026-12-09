import SwiftUI

// Aba do intérprete: pedidos recebidos. Tocar em um pedido abre o perfil do contratante,
// onde o intérprete aceita ou recusa.
struct VerAgendamentosView: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 16) {
                    if let usuario = store.usuarioAtual {
                        let lista = store.agendamentos(doInterprete: usuario.id)

                        if lista.isEmpty {
                            ContentUnavailableView("Nenhum pedido ainda",
                                                   systemImage: "calendar",
                                                   description: Text("Os pedidos dos contratantes aparecem aqui."))
                        }

                        ForEach(lista) { pedido in
                            NavigationLink {
                                PerfilContratanteView(agendamento: pedido)
                            } label: {
                                cartao(pedido)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(20)
            }
            .navigationTitle("Agendamentos")
        }
    }

    private func cartao(_ pedido: Agendamento) -> some View {
        CartaoArea {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(store.usuario(id: pedido.contratanteID)?.nome ?? "Contratante")
                        .font(.headline)
                    Spacer()
                    EtiquetaDeStatus(status: pedido.status)
                    BolinhaDeNovas(quantidade: store.naoLidas(agendamentoID: pedido.id))
                }
                Text(pedido.inicio.textoDia).foregroundStyle(.secondary)
                Text(pedido.textoPeriodo).foregroundStyle(.secondary)
                if !pedido.local.isEmpty {
                    Text(pedido.local).foregroundStyle(.secondary)
                }
                if !pedido.objetivo.isEmpty {
                    Text(pedido.objetivo)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }
        }
    }
}

#Preview {
    VerAgendamentosView()
        .environment(PreviewDados.comInterprete())
        .temaPonte()
}
