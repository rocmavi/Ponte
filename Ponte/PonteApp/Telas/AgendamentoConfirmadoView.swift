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

            AvatarQuadrado(simbolo: "checkmark", tamanho: 300, cor: .green)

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
                .buttonStyle(PilulaAzul())
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
        }
        .navigationBarBackButtonHidden(true)
    }
}
