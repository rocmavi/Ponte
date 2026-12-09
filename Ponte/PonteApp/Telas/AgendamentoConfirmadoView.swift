import SwiftUI

// Depois de enviar o pedido.
struct AgendamentoConfirmadoView: View {
    let agendamentoID: UUID
    let voltar: () -> Void
    @Environment(AppStore.self) private var store

    var body: some View {
        let agendamento = store.agendamento(id: agendamentoID)
        let interprete = agendamento.flatMap { store.usuario(id: $0.interpreteID) }

        VStack(spacing: 10) {
            Spacer()

            AvatarQuadrado(simbolo: "paperplane.fill", tamanho: 200, cor: Tema.sucesso)

            Text("Pedido enviado")
                .font(.title2.bold())
                .padding(.top, 16)

            if let agendamento, let interprete {
                Text(interprete.nome)
                Text("\(agendamento.inicio.textoDia), \(agendamento.textoPeriodo)")
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                Text(agendamento.local)
                    .foregroundStyle(.secondary)
            }

            Text("Agora é só esperar a resposta do intérprete. Se ele aceitar, a conversa abre em “Meus pedidos”.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
                .padding(.top, 8)

            Spacer()

            Button("Voltar ao início", action: voltar)
                .buttonStyle(PilulaPrincipal())
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
        }
        .navigationBarBackButtonHidden(true)
    }
}

#Preview {
    let loja = PreviewDados.comContratante()
    NavigationStack {
        AgendamentoConfirmadoView(agendamentoID: loja.agendamentos[0].id, voltar: {})
    }
    .environment(loja)
    .temaPonte()
}
