import SwiftUI

// Tela "Ver perfil do intérprete", vista pelo contratante.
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
                            LinhaInfo(titulo: "Nome", valor: interprete.nome)
                            LinhaInfo(titulo: "Línguas", valor: interprete.linguas)
                            LinhaInfo(titulo: "Formação", valor: interprete.formacao)
                            LinhaInfo(titulo: "Cidade", valor: interprete.cidade)
                        }
                        .padding(.horizontal, 20)
                    }
                }

                NavigationLink(value: RotaAgendamento.dataHorario(interpreteID)) {
                    Text("Escolher data e horário")
                }
                .buttonStyle(PilulaPrincipal())
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
            }
            .navigationTitle("Perfil")
            .navigationBarTitleDisplayMode(.inline)
        } else {
            ContentUnavailableView("Intérprete não encontrado", systemImage: "questionmark.circle")
        }
    }
}

#Preview {
    NavigationStack { PerfilInterpreteView(interpreteID: PreviewDados.interprete.id) }
        .environment(PreviewDados.comContratante())
        .temaPonte()
}
