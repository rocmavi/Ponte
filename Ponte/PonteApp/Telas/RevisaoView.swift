import SwiftUI

// Revisão do pedido: o contratante confere, escreve local e objetivo e envia.
struct RevisaoView: View {
    let interpreteID: UUID
    let inicio: Date
    let fim: Date
    @Binding var caminho: NavigationPath
    @Environment(AppStore.self) private var store

    @State private var local = ""
    @State private var objetivo = ""
    @State private var mensagemDeErro: String?

    private var podeEnviar: Bool {
        !local.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !objetivo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        let interprete = store.usuario(id: interpreteID)

        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 0) {
                    LinhaInfo(titulo: "Intérprete", valor: interprete?.nome ?? "")
                    LinhaInfo(titulo: "Dia", valor: inicio.textoDia)
                    LinhaInfo(titulo: "Horário", valor: "\(inicio.textoHora) às \(fim.textoHora)")
                    LinhaCampo(titulo: "Local", texto: $local, placeholder: "Endereço ou link da reunião")
                    CampoTextoLongo(titulo: "Objetivo", texto: $objetivo,
                                    placeholder: "Para que você precisa do intérprete?")
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
            }

            Button("Enviar pedido", action: enviar)
                .buttonStyle(PilulaPrincipal())
                .disabled(!podeEnviar)
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
        }
        .navigationTitle("Revisão")
        .navigationBarTitleDisplayMode(.inline)
        .alertaDeErro($mensagemDeErro)
    }

    private func enviar() {
        do {
            let pedido = try store.agendar(interprete: interpreteID, inicio: inicio, fim: fim,
                                           local: local, objetivo: objetivo)
            caminho.append(RotaAgendamento.confirmado(pedido.id))
        } catch {
            mensagemDeErro = error.localizedDescription
        }
    }
}

#Preview {
    let inicio = PreviewDados.daquiATresDias
    NavigationStack {
        RevisaoView(interpreteID: PreviewDados.interprete.id, inicio: inicio,
                    fim: inicio.addingTimeInterval(7200), caminho: .constant(NavigationPath()))
    }
    .environment(PreviewDados.comContratante())
    .temaPonte()
}
