import SwiftUI
import AuthenticationServices
#if canImport(GoogleSignIn)
import GoogleSignIn
#endif

// Botões (só o símbolo) de login social usados nas telas Entrar e Criar conta.
//
// Apple: precisa da capacidade "Sign in with Apple" em Signing & Capabilities.
// Google: usa o pacote GoogleSignIn, o GIDClientID e o URL Scheme no Info do projeto.
struct BotoesLoginSocial: View {
    let aoReceber: (ContaSocial) -> Void
    let aoFalhar: (String) -> Void
    @State private var apple = LoginApple()

    var body: some View {
        HStack(spacing: 20) {
            // Apple: ícone do sistema (não precisa de imagem nos Assets).
            BotaoRedondo(acao: { apple.iniciar(aoReceber: aoReceber, aoFalhar: aoFalhar) }) {
                Image(systemName: "apple.logo")
                    .font(.system(size: 26))
                    .foregroundStyle(.primary)
            }

            // Google: imagem "logo-google" nos Assets.
            BotaoRedondo(acao: entrarComGoogle) {
                Image("logo-google")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 26, height: 26)
            }
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Google

    private func entrarComGoogle() {
        #if canImport(GoogleSignIn)
        guard let raiz = UIApplication.shared.connectedScenes
            .compactMap({ ($0 as? UIWindowScene)?.keyWindow })
            .first?.rootViewController else {
            aoFalhar("Não foi possível abrir o login do Google.")
            return
        }
        GIDSignIn.sharedInstance.signIn(withPresenting: raiz) { resultado, erro in
            if let erro {
                if (erro as NSError).code == GIDSignInError.canceled.rawValue { return }
                aoFalhar("Não foi possível entrar com o Google.")
                return
            }
            guard let usuario = resultado?.user, let perfil = usuario.profile else {
                aoFalhar("Não foi possível ler a conta do Google.")
                return
            }
            aoReceber(ContaSocial(provedor: .google,
                                  id: usuario.userID ?? perfil.email,
                                  email: perfil.email,
                                  nome: perfil.name))
        }
        #else
        aoFalhar("O login com o Gmail ainda não está configurado neste protótipo. Use e-mail e senha ou a Apple.")
        #endif
    }
}

// Botão redondo com um símbolo dentro.
private struct BotaoRedondo<Conteudo: View>: View {
    let acao: () -> Void
    let conteudo: Conteudo

    init(acao: @escaping () -> Void, @ViewBuilder conteudo: () -> Conteudo) {
        self.acao = acao
        self.conteudo = conteudo()
    }

    var body: some View {
        Button(action: acao) {
            conteudo
                .frame(width: 56, height: 56)
                .background(Circle().fill(Tema.superficie))
                .overlay(Circle().strokeBorder(Color.secondary.opacity(0.4), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}

// Faz o pedido de login da Apple e entrega o resultado.
final class LoginApple: NSObject, ASAuthorizationControllerDelegate, ASAuthorizationControllerPresentationContextProviding {
    private var aoReceber: ((ContaSocial) -> Void)?
    private var aoFalhar: ((String) -> Void)?

    func iniciar(aoReceber: @escaping (ContaSocial) -> Void, aoFalhar: @escaping (String) -> Void) {
        self.aoReceber = aoReceber
        self.aoFalhar = aoFalhar
        let pedido = ASAuthorizationAppleIDProvider().createRequest()
        pedido.requestedScopes = [.fullName, .email]
        let controle = ASAuthorizationController(authorizationRequests: [pedido])
        controle.delegate = self
        controle.presentationContextProvider = self
        controle.performRequests()
    }

    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        let cenas = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        if let janela = cenas.compactMap({ $0.keyWindow }).first ?? cenas.flatMap({ $0.windows }).first {
            return janela
        }
        guard let cena = cenas.first else {
            preconditionFailure("Nenhuma cena aberta para mostrar o login da Apple.")
        }
        return ASPresentationAnchor(windowScene: cena)
    }

    func authorizationController(controller: ASAuthorizationController,
                                 didCompleteWithAuthorization authorization: ASAuthorization) {
        guard let credencial = authorization.credential as? ASAuthorizationAppleIDCredential else {
            aoFalhar?("Não foi possível ler a conta da Apple.")
            return
        }
        // A Apple só devolve nome e e-mail na primeira vez que a pessoa autoriza.
        let nome = PersonNameComponentsFormatter().string(from: credencial.fullName ?? PersonNameComponents())
        aoReceber?(ContaSocial(provedor: .apple,
                               id: credencial.user,
                               email: credencial.email ?? "",
                               nome: nome))
    }

    func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) {
        print("Erro Apple:", error)   // aparece no console do Xcode; pode apagar depois
        if (error as? ASAuthorizationError)?.code == .canceled { return }
        aoFalhar?("Não foi possível entrar com a Apple. Confira se a capacidade Sign in with Apple está ligada no Xcode e se o aparelho está com o Apple ID conectado.")
    }
}
