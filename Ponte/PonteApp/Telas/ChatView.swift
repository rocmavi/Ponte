import SwiftUI

// Conversa entre contratante e intérprete. Só existe depois que o intérprete aceita o pedido.
struct ChatView: View {
    let agendamentoID: UUID
    @Environment(AppStore.self) private var store
    @State private var texto = ""

    var body: some View {
        if let agendamento = store.agendamento(id: agendamentoID), store.podeConversar(no: agendamento) {
            conversa(agendamento)
        } else {
            ContentUnavailableView("Conversa indisponível",
                                   systemImage: "bubble.left.and.exclamationmark.bubble.right",
                                   description: Text("A conversa abre depois que o intérprete aceitar o pedido."))
        }
    }

    private func conversa(_ agendamento: Agendamento) -> some View {
        let atual = store.usuarioAtual
        let outroID = atual?.id == agendamento.interpreteID ? agendamento.contratanteID : agendamento.interpreteID
        let outro = store.usuario(id: outroID)
        let lista = store.mensagens(doAgendamento: agendamento.id)

        return VStack(spacing: 0) {
            ScrollViewReader { leitor in
                ScrollView {
                    LazyVStack(spacing: 8) {
                        Text("\(agendamento.inicio.textoDia), \(agendamento.textoPeriodo)")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .padding(.vertical, 8)

                        ForEach(lista) { mensagem in
                            BalaoDeMensagem(texto: mensagem.texto, minha: mensagem.autorID == atual?.id)
                                .id(mensagem.id)
                        }
                    }
                    .padding(.horizontal, 16)
                }
                .onAppear {
                    store.marcarComoLida(agendamentoID: agendamento.id)
                    if let ultima = lista.last { leitor.scrollTo(ultima.id, anchor: .bottom) }
                }
                .onChange(of: lista.count) { _, _ in
                    store.marcarComoLida(agendamentoID: agendamento.id)
                    if let ultima = lista.last {
                        withAnimation { leitor.scrollTo(ultima.id, anchor: .bottom) }
                    }
                }
            }

            Divider()

            HStack(spacing: 10) {
                TextField("Mensagem", text: $texto, axis: .vertical)
                    .lineLimit(1...4)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(Capsule().fill(Tema.superficie))
                    .overlay(Capsule().strokeBorder(Color.secondary.opacity(0.3), lineWidth: 1))

                Button(action: enviar) {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.system(size: 34))
                }
                .disabled(texto.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
        .navigationTitle(outro?.nome ?? "Conversa")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func enviar() {
        store.enviarMensagem(agendamentoID: agendamentoID, texto: texto)
        texto = ""
    }
}

private struct BalaoDeMensagem: View {
    let texto: String
    let minha: Bool

    var body: some View {
        HStack {
            if minha { Spacer(minLength: 48) }
            Text(texto)
                .foregroundStyle(minha ? Color.white : Color.primary)
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(minha ? Tema.principal : Color.secondary.opacity(0.18))
                )
            if !minha { Spacer(minLength: 48) }
        }
    }
}

#Preview {
    let loja = PreviewDados.comConversa()
    NavigationStack { ChatView(agendamentoID: loja.agendamentos[0].id) }
        .environment(loja)
        .temaPonte()
}
