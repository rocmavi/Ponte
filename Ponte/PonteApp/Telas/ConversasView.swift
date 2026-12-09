import SwiftUI

// Aba "Conversas" (contratante e intérprete): pedidos aceitos, com bolinha vermelha
// quando há mensagens novas.
struct ConversasView: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                if store.conversas.isEmpty {
                    ContentUnavailableView("Nenhuma conversa ainda",
                                           systemImage: "bubble.left.and.bubble.right",
                                           description: Text("A conversa abre depois que o intérprete aceitar um pedido."))
                }

                ForEach(store.conversas) { pedido in
                    NavigationLink {
                        ChatView(agendamentoID: pedido.id)
                    } label: {
                        linha(pedido)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(20)
        }
        .navigationTitle("Conversas")
    }

    private func linha(_ pedido: Agendamento) -> some View {
        let euSouOInterprete = store.usuarioAtual?.id == pedido.interpreteID
        let outro = store.usuario(id: euSouOInterprete ? pedido.contratanteID : pedido.interpreteID)
        let ultima = store.mensagens(doAgendamento: pedido.id).last

        return CartaoArea {
            HStack(spacing: 14) {
                if let outro { FotoDoUsuario(usuario: outro, tamanho: 52) }
                VStack(alignment: .leading, spacing: 4) {
                    Text(outro?.nome ?? "Conversa").font(.headline)
                    Text(ultima?.texto ?? "Toque para começar a conversa")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer()
                BolinhaDeNovas(quantidade: store.naoLidas(agendamentoID: pedido.id))
            }
        }
    }
}

#Preview {
    NavigationStack { ConversasView() }
        .environment(PreviewDados.comConversa())
        .temaPonte()
}
