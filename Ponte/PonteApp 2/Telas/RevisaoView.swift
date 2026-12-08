import SwiftUI

// Tela "Revisão": confere o pedido, informa o local e agenda.
struct RevisaoView: View {
    let interpreteID: UUID
    let inicio: Date
    @Binding var caminho: NavigationPath
    @Environment(AppStore.self) private var store

    @State private var local = ""
    @State private var mensagemDeErro: String?

    private var localPreenchido: Bool {
        !local.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        let interprete = store.usuario(id: interpreteID)

        VStack(spacing: 0) {
            VStack(spacing: 0) {
                LinhaInfo(titulo: "Intérprete", valor: interprete?.nome ?? "")
                LinhaInfo(titulo: "Dia", valor: inicio.textoDia)
                LinhaInfo(titulo: "Horário", valor: inicio.textoHora)
                LinhaCampo(titulo: "Local", texto: $local, placeholder: "Endereço do atendimento")
            }
            .padding(.horizontal, 20)
            .padding(.top, 24)

            Spacer()

            Button("Agendar intérprete", action: agendar)
                .buttonStyle(PilulaPrincipal())
                .disabled(!localPreenchido)
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
        }
        .navigationTitle("Revise seu pedido")
        .navigationBarTitleDisplayMode(.inline)
        .alertaDeErro($mensagemDeErro)
    }

    private func agendar() {
        do {
            let novo = try store.agendar(interprete: interpreteID, inicio: inicio, local: local)
            caminho.append(RotaAgendamento.confirmado(novo.id))
        } catch {
            mensagemDeErro = error.localizedDescription
        }
    }
}

#Preview {
    NavigationStack {
        RevisaoView(interpreteID: PreviewDados.interprete.id,
                    inicio: PreviewDados.daquiATresDias,
                    caminho: .constant(NavigationPath()))
    }
    .environment(PreviewDados.comContratante())
    .temaPonte()
}
