import SwiftUI

// Tela "Ver perfil do contratante", vista pelo intérprete a partir de um agendamento.
// Decisão de privacidade em aberto: aqui o telefone já aparece. Se o time preferir,
// mostre-o só depois que o intérprete aceitar o pedido.
struct PerfilContratanteView: View {
    let agendamento: Agendamento
    @Environment(AppStore.self) private var store

    var body: some View {
        let contratante = store.usuario(id: agendamento.contratanteID)

        ScrollView {
            VStack(spacing: 24) {
                Group {
                    if let contratante {
                        FotoDoUsuario(usuario: contratante, tamanho: 200, simbolo: "building.2.fill")
                    } else {
                        AvatarQuadrado(simbolo: "building.2.fill", tamanho: 200)
                    }
                }
                .padding(.top, 16)

                VStack(spacing: 0) {
                    LinhaInfo(titulo: "Nome", valor: contratante?.nome ?? "")
                    LinhaInfo(titulo: "Tipo", valor: contratante?.tipoContratante ?? "")
                    LinhaInfo(titulo: "Organização", valor: contratante?.organizacao ?? "")
                    LinhaInfo(titulo: "Cidade", valor: contratante?.cidade ?? "")
                    LinhaInfo(titulo: "Telefone", valor: contratante?.telefone ?? "")
                    LinhaInfo(titulo: "Dia", valor: agendamento.inicio.textoDia)
                    LinhaInfo(titulo: "Horário", valor: agendamento.inicio.textoHora)
                    LinhaInfo(titulo: "Local", valor: agendamento.local)
                }
                .padding(.horizontal, 20)
            }
        }
        .navigationTitle("Pedido")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    let loja = PreviewDados.comInterprete()
    NavigationStack { PerfilContratanteView(agendamento: loja.agendamentos[0]) }
        .environment(loja)
        .temaPonte()
}
