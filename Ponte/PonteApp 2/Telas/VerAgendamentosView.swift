import SwiftUI

// Tela "Ver agendamento" (aba do intérprete): lista de pedidos recebidos.
// No MVP não há notificação: o intérprete vê os pedidos novos ao abrir esta aba.
struct VerAgendamentosView: View {
    @Environment(AppStore.self) private var store

    private var lista: [Agendamento] {
        guard let usuario = store.usuarioAtual else { return [] }
        return store.agendamentos(doInterprete: usuario.id)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 16) {
                    if lista.isEmpty {
                        ContentUnavailableView("Nenhum agendamento ainda",
                                               systemImage: "calendar",
                                               description: Text("Quando um contratante agendar, o pedido aparece aqui."))
                    }

                    ForEach(lista) { agendamento in
                        NavigationLink {
                            PerfilContratanteView(agendamento: agendamento)
                        } label: {
                            CartaoArea {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(store.usuario(id: agendamento.contratanteID)?.nome ?? "Contratante")
                                        .font(.headline)
                                    Text("\(agendamento.inicio.textoDia), \(agendamento.inicio.textoHora)")
                                        .foregroundStyle(.secondary)
                                    Text(agendamento.local)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(20)
            }
            .navigationTitle("Agendamentos")
        }
    }
}

#Preview {
    VerAgendamentosView()
        .environment(PreviewDados.comInterprete())
        .temaPonte()
}
