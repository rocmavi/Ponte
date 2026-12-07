import SwiftUI

// Tela de entrada e criação de conta.
struct EntrarView: View {
    enum Modo {
        case entrar
        case criarConta(PapelUsuario)
    }

    let modo: Modo
    @Binding var caminho: NavigationPath
    @Environment(AppStore.self) private var store

    @State private var nome = ""
    @State private var email = ""
    @State private var senha = ""
    @State private var confirmacao = ""
    @State private var mensagemDeErro: String?

    private var papelDaConta: PapelUsuario? {
        if case .criarConta(let papel) = modo { return papel }
        return nil
    }

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 0) {
                if papelDaConta != nil {
                    LinhaCampo(titulo: "Nome:", texto: $nome, placeholder: "Seu nome")
                }
                LinhaCampo(titulo: "E-mail:", texto: $email, placeholder: "seu@email.com")
                LinhaCampo(titulo: "Senha:", texto: $senha, placeholder: "Senha", seguro: true)
                if papelDaConta != nil {
                    LinhaCampo(titulo: "Senha conf.:", texto: $confirmacao,
                               placeholder: "Repita a senha", seguro: true)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 24)

            Spacer()

            Button(papelDaConta == nil ? "Entrar" : "Continuar", action: confirmar)
                .buttonStyle(PilulaAzul())
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
        }
        .navigationTitle(papelDaConta == nil ? "Entrar" : "Criar a conta")
        .navigationBarTitleDisplayMode(.large)
        .alertaDeErro($mensagemDeErro)
    }

    private func confirmar() {
        do {
            if let papel = papelDaConta {
                try store.validarCriacaoDeConta(nome: nome, email: email,
                                                senha: senha, confirmacao: confirmacao)
                caminho.append(RotaEntrada.cadastro(papel,
                                                    nome: nome.trimmingCharacters(in: .whitespaces),
                                                    email: email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
                                                    senhaHash: AppStore.gerarHash(senha)))
            } else {
                try store.entrar(email: email, senha: senha)
                caminho = NavigationPath()
            }
        } catch {
            mensagemDeErro = error.localizedDescription
        }
    }
}
