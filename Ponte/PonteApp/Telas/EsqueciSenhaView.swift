import SwiftUI

// Tela "Esqueci a senha".
// Protótipo: troca a senha direto no aparelho. No app final, o servidor envia
// um e-mail com um link para a pessoa criar uma senha nova.
struct EsqueciSenhaView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var email = ""
    @State private var novaSenha = ""
    @State private var confirmacao = ""
    @State private var mensagemDeErro: String?
    @State private var concluido = false

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Escreva o e-mail da conta e escolha uma senha nova.")
                        .foregroundStyle(Tema.textoSecundario)

                    VStack(spacing: 0) {
                        LinhaCampo(titulo: "E-mail:", texto: $email,
                                   placeholder: "nome@email.com", teclado: .emailAddress)
                        LinhaCampo(titulo: "Nova senha:", texto: $novaSenha,
                                   placeholder: "Nova senha", seguro: true)
                        LinhaCampo(titulo: "Senha conf.:", texto: $confirmacao,
                                   placeholder: "Repita a senha", seguro: true)
                    }

                    Text("Neste protótipo, a senha é trocada direto no aparelho. No app final, enviaremos um link por e-mail.")
                        .font(.footnote)
                        .foregroundStyle(Tema.textoSecundario)

                Button("Redefinir senha", action: redefinir)
                    .buttonStyle(PilulaPrincipal())
                    .padding(.top, 8)
                }
                .padding(.horizontal, 20)
                .padding(.top, 24)
            }
        }
        .fundoPonte()
        .navigationTitle("Esqueci a senha")
        .navigationBarTitleDisplayMode(.inline)
        .alertaDeErro($mensagemDeErro)
        .alert("Senha redefinida", isPresented: $concluido) {
            Button("OK") { dismiss() }
        } message: {
            Text("Entre com a senha nova.")
        }
    }

    private func redefinir() {
        do {
            try store.redefinirSenha(email: email, novaSenha: novaSenha, confirmacao: confirmacao)
            Chaveiro.apagar() // a senha lembrada ficou velha
            concluido = true
        } catch {
            mensagemDeErro = error.localizedDescription
        }
    }
}

#Preview {
    NavigationStack { EsqueciSenhaView() }
        .environment(PreviewDados.semLogin())
        .temaPonte()
}
