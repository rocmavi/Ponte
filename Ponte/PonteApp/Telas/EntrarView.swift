import SwiftUI

// Tela "Entrar": e-mail e senha, lembrar a senha, esqueci a senha, login social
// e atalho para quem ainda não tem conta.
struct EntrarView: View {
    @Binding var caminho: NavigationPath
    @Environment(AppStore.self) private var store

    @State private var email = ""
    @State private var senha = ""
    @State private var lembrar = false
    @State private var mensagemDeErro: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                VStack(spacing: 0) {
                    LinhaCampo(titulo: "E-mail:", texto: $email,
                               placeholder: "nome@email.com", teclado: .emailAddress)
                    LinhaCampo(titulo: "Senha:", texto: $senha, placeholder: "Senha", seguro: true)
                }

                Toggle("Lembrar a senha", isOn: $lembrar)

                HStack {
                    Spacer()
                    NavigationLink(value: RotaEntrada.esqueciSenha) {
                        Text("Esqueci a senha")
                            .font(.subheadline)
                    }
                }

                Button("Entrar", action: entrar)
                    .buttonStyle(PilulaPrincipal())

                SeparadorOu()

                BotoesLoginSocial(aoReceber: entrarComSocial, aoFalhar: { mensagemDeErro = $0 })

                HStack(spacing: 4) {
                    Text("Não tem conta?")
                        .foregroundStyle(Tema.textoSecundario)
                    NavigationLink(value: RotaEntrada.criarConta(.contratante)) {
                        Text("Cadastre-se")
                            .fontWeight(.semibold)
                    }
                }
                .font(.subheadline)
            }
            .padding(.horizontal, 20)
            .padding(.top, 24)
            .padding(.bottom, 16)
        }
        .fundoPonte()
        .navigationTitle("Entrar")
        .navigationBarTitleDisplayMode(.large)
        .onAppear(perform: preencherLembrado)
        .alertaDeErro($mensagemDeErro)
    }

    // Se a pessoa marcou "Lembrar a senha" da última vez, já preenche os campos.
    private func preencherLembrado() {
        guard email.isEmpty, senha.isEmpty, let guardado = Chaveiro.ler() else { return }
        email = guardado.email
        senha = guardado.senha
        lembrar = true
    }

    private func entrar() {
        do {
            try store.entrar(email: email, senha: senha)
            if lembrar {
                Chaveiro.salvar(email: email, senha: senha)
            } else {
                Chaveiro.apagar()
            }
            caminho = NavigationPath()
        } catch {
            mensagemDeErro = error.localizedDescription
        }
    }

    private func entrarComSocial(_ conta: ContaSocial) {
        do {
            let entrou = try store.entrarComSocial(conta)
            if !entrou {
                mensagemDeErro = "Ainda não existe uma conta ligada a esse login. Toque em Cadastre-se para criar uma."
            }
        } catch {
            mensagemDeErro = error.localizedDescription
        }
    }
}

#Preview {
    NavigationStack { EntrarView(caminho: .constant(NavigationPath())) }
        .environment(PreviewDados.semLogin())
        .temaPonte()
}
