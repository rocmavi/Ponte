import SwiftUI

// Tela "Seu perfil" (contratante e intérprete).
struct SeuPerfilView: View {
    let usuario: Usuario
    @Environment(AppStore.self) private var store

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                AvatarQuadrado(simbolo: "person.fill", tamanho: 200)
                    .padding(.top, 16)

                VStack(spacing: 0) {
                    LinhaInfo(titulo: "Nome", valor: usuario.nome)

                    if usuario.papel == .contratante {
                        LinhaInfo(titulo: "Tipo", valor: usuario.tipoContratante)
                        LinhaInfo(titulo: "Organização", valor: usuario.organizacao)
                        LinhaInfo(titulo: "Telefone", valor: usuario.telefone)
                        LinhaInfo(titulo: "Cidade", valor: usuario.cidade)
                    } else {
                        LinhaInfo(titulo: "Línguas", valor: usuario.linguas)
                        LinhaInfo(titulo: "Formação", valor: usuario.formacao)
                        LinhaInfo(titulo: "Telefone", valor: usuario.telefone)
                        LinhaInfo(titulo: "Cidade", valor: usuario.cidade)

                        Toggle("Aparece na lista", isOn: Binding(
                            get: { usuario.disponivel },
                            set: { novoValor in
                                store.atualizarUsuarioAtual { $0.disponivel = novoValor }
                            }
                        ))
                        .padding(.vertical, 8)
                        Divider()
                    }
                }
                .padding(.horizontal, 20)

                Button("Sair", role: .destructive) { store.sair() }
                    .padding(.top, 8)
            }
        }
        .navigationTitle("Seu perfil")
        .navigationBarTitleDisplayMode(.inline)
    }
}
