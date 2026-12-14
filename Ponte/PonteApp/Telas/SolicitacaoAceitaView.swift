import SwiftUI

// Sheet que aparece para o intérprete depois de aceitar uma solicitação.
// O WhatsApp só abre se ela tocar no botão; se não quiser agora, é só fechar e chamar depois.
struct SolicitacaoAceitaView: View {
    let agendamentoID: UUID
    let fechar: () -> Void
    @Environment(AppStore.self) private var store

    var body: some View {
        let agendamento = store.agendamento(id: agendamentoID)
        let contratante = agendamento.flatMap { store.usuario(id: $0.contratanteID) }

        VStack(spacing: 10) {
            Spacer()

            AvatarQuadrado(simbolo: "checkmark", tamanho: 200, cor: Tema.sucesso)

            Text("Solicitação aceita")
                .font(.title2.bold())
                .padding(.top, 16)

            if let agendamento, let contratante {
                Text(contratante.nome)
                Text("\(agendamento.inicio.textoDia), \(agendamento.textoPeriodo)")
                    .foregroundStyle(Tema.textoSecundario)
                    .multilineTextAlignment(.center)
                Text(agendamento.local)
                    .foregroundStyle(Tema.textoSecundario)
            }

            Text("Agora vocês podem combinar os detalhes pelo WhatsApp. Se preferir, feche e chame depois pelo perfil do solicitante.")
                .font(.footnote)
                .foregroundStyle(Tema.textoSecundario)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
                .padding(.top, 8)

            Spacer()

            VStack(spacing: 10) {
                if let agendamento, let contratante {
                    BotaoWhatsApp(
                        telefone: contratante.telefone,
                        mensagem: agendamento.textoParaOContratante(
                            nomeDoContratante: contratante.nome,
                            nomeDoInterprete: store.usuarioAtual?.nome ?? ""),
                        comoPilula: true)
                }

                Button("Agora não", action: fechar)
                    .padding(.vertical, 6)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 12)
        }
    }
}

#Preview {
    let loja = PreviewDados.comContratante()
    NavigationStack {
        SolicitacaoAceitaView(agendamentoID: loja.agendamentos[0].id, fechar: {})
    }
    .environment(loja)
    .temaPonte()
}
