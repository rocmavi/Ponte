import SwiftUI

// Perfil do intérprete visto pelo contratante.
// Telefone e redes sociais só aparecem depois que o intérprete aceitar um pedido.
struct PerfilInterpreteView: View {
    let interpreteID: UUID
    @Environment(AppStore.self) private var store

    var body: some View {
        if let interprete = store.usuario(id: interpreteID) {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(spacing: 24) {
                        FotoDoUsuario(usuario: interprete, tamanho: 200)
                            .padding(.top, 16)

                        VStack(spacing: 0) {
                            LinhaInfo(titulo: "Nome:", valor: interprete.nome)
                            LinhaInfo(titulo: "Sobre:", valor: interprete.resumo)
                            LinhaInfo(titulo: "Línguas:", valor: interprete.linguas)
                            LinhaInfo(titulo: "Formação:", valor: interprete.formacao)
                            LinhaInfo(titulo: "Área de atuação:", valor: interprete.areasDeAtuacao)
                            LinhaInfo(titulo: "Horários:", valor: interprete.resumoDosHorarios)
                            LinhaInfo(titulo: "Cidade:", valor: interprete.cidade)

                            if store.podeVerContatoDoInterprete(interprete) {
                                LinhaInfo(titulo: "Telefone:", valor: interprete.telefone)
                                LinhaInfo(titulo: "Redes sociais:", valor: interprete.redesSociais)
                            } else {
                                Text("O telefone e as redes sociais aparecem depois que o intérprete aceitar seu pedido.")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.top, 12)
                            }
                        }
                        .padding(.horizontal, 20)
                    }
                }

                NavigationLink(value: RotaAgendamento.dataHorario(interprete.id)) {
                    Text("Escolher data e horário")
                }
                .buttonStyle(PilulaPrincipal())
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
            }
            .navigationTitle("Perfil do intérprete")
            .navigationBarTitleDisplayMode(.inline)
        } else {
            ContentUnavailableView("Intérprete não encontrado", systemImage: "person.slash")
        }
    }
}

#Preview {
    let loja = PreviewDados.comContratante()
    NavigationStack { PerfilInterpreteView(interpreteID: PreviewDados.interprete.id) }
        .environment(loja)
        .temaPonte()
}
