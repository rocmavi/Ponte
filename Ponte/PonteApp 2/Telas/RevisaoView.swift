import SwiftUI

// Tela "Revisão": confere o pedido, informa o local e agenda.
struct RevisaoView: View {
    let interpreteID: UUID
    let inicio: Date
    @Binding var caminho: NavigationPath
    @Environment(AppStore.self) private var store

    @State private var local = ""
    @State private var objetivo = ""
    @State private var mensagemDeErro: String?

    private var podeAgendar: Bool {
        !local.trimmingCharacters(in: .whitespaces).isEmpty
            && !objetivo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        let interprete = store.usuario(id: interpreteID)

        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 0) {
                    LinhaInfo(titulo: "Intérprete", valor: interprete?.nome ?? "")
                    LinhaInfo(titulo: "Dia", valor: inicio.textoDia)
                    LinhaInfo(titulo: "Horário", valor: inicio.textoHora)
                    LinhaCampo(titulo: "Local", texto: $local, placeholder: "Endereço do atendimento")
                    CampoTextoLongo(titulo: "Objetivo do atendimento", texto: $objetivo,
                                    placeholder: "Explique para que você precisa do intérprete nesse local (evento, consulta, aula...)")
                }
                .padding(.horizontal, 20)
                .padding(.top, 24)
            }

            Button("Agendar intérprete", action: agendar)
                .buttonStyle(PilulaPrincipal())
                .disabled(!podeAgendar)
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
        }
        .navigationTitle("Revise seu pedido")
        .navigationBarTitleDisplayMode(.inline)
        .alertaDeErro($mensagemDeErro)
    }

    private func agendar() {
        do {
            let novo = try store.agendar(interprete: interpreteID, inicio: inicio,
                                         local: local, objetivo: objetivo)
            caminho.append(RotaAgendamento.confirmado(novo.id))
        } catch {
            mensagemDeErro = error.localizedDescription
        }
    }
}
