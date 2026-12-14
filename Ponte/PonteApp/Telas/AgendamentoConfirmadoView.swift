import SwiftUI

// Sheet que aparece depois de enviar a solicitação.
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

            Text("Solicitação enviada")
                .font(.title2.bold())
                .padding(.top, 16)

            if let agendamento, let interprete {
                Text(interprete.nome)
                Text("\(agendamento.inicio.textoDia), \(agendamento.textoPeriodo)")
                    .foregroundStyle(Tema.textoSecundario)
                    .multilineTextAlignment(.center)
                Text(agendamento.local)
                    .foregroundStyle(Tema.textoSecundario)
            }

            Text("Agora é só esperar a resposta do intérprete. Você acompanha em “Meus agendamentos”.")
                .font(.footnote)
                .foregroundStyle(Tema.textoSecundario)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
                .padding(.top, 8)

            Spacer()

            Button("Ver meus agendamentos", action: voltar)
                .buttonStyle(PilulaPrincipal())
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
        }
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
