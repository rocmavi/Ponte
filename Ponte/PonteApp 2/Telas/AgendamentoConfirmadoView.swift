import SwiftUI

// Tela "Agendamento confirmação".
struct AgendamentoConfirmadoView: View {
    let agendamentoID: UUID
    let voltar: () -> Void
    @Environment(AppStore.self) private var store

    var body: some View {
        let agendamento = store.agendamento(id: agendamentoID)
        let interprete = agendamento.flatMap { store.usuario(id: $0.interpreteID) }

        VStack(spacing: 10) {
            Spacer()

            AvatarQuadrado(simbolo: "checkmark", tamanho: 200, cor: Tema.sucesso)

            Text("Agendamento confirmado")
                .font(.title2.bold())
                .padding(.top, 16)

            if let agendamento, let interprete {
                Text(interprete.nome)
                Text("\(agendamento.inicio.textoDia), \(agendamento.inicio.textoHora)")
                    .foregroundStyle(.secondary)
                Text(agendamento.local)
                    .foregroundStyle(.secondary)
            }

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
