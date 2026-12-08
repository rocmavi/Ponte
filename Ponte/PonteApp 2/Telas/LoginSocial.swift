import SwiftUI
import AuthenticationServices
#if canImport(GoogleSignIn)
import GoogleSignIn
#endif

// Linha com os símbolos das marcas: Apple (iCloud), Gmail e LinkedIn.
//
// Apple: precisa da capacidade "Sign in with Apple" em Signing & Capabilities.
// Gmail: só funciona depois de adicionar o pacote GoogleSignIn; sem ele, mostra um aviso.
// LinkedIn: precisa de um servidor; por enquanto mostra um aviso.
struct BotoesLoginSocial: View {
    let aoReceber: (ContaSocial) -> Void
    let aoFalhar: (String) -> Void
    @State private var loginApple = LoginApple()

    var body: some View {
        HStack(spacing: 36) {
            BotaoIcone(rotulo: "Continuar com a Apple", icone: .simbolo("apple.logo")) {
                loginApple.entrar(aoReceber: aoReceber, aoFalhar: aoFalhar)
            }
            BotaoIcone(rotulo: "Continuar com o Gmail",
                       icone: .imagem("logo-google", alternativa: "G"),
                       acao: entrarComGoogle)
            BotaoIcone(rotulo: "Continuar com o LinkedIn",
                       icone: .imagem("logo-linkedin", alternativa: "in"),
                       acao: entrarComLinkedIn)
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

    // MARK: - LinkedIn

    private func entrarComLinkedIn() {
        aoFalhar("O login com o LinkedIn precisa de um servidor para ser concluído com segurança. Por enquanto, use e-mail e senha, o Gmail ou a Apple.")
    }
}

// MARK: - Botão só com o símbolo da marca

private enum IconeDaMarca {
    case simbolo(String)
    case imagem(String, alternativa: String)
}

private struct BotaoIcone: View {
    let rotulo: String
    let icone: IconeDaMarca
    let acao: () -> Void

    var body: some View {
        Button(action: acao) {
            desenho
                .frame(width: 56, height: 56)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(rotulo)
    }

    @ViewBuilder
    private var desenho: some View {
        switch icone {
        case .simbolo(let nome):
            Image(systemName: nome)
                .font(.system(size: 30))
                .foregroundStyle(.primary)
        case .imagem(let nome, let alternativa):
            if UIImage(named: nome) != nil {
                Image(nome)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 30, height: 30)
            } else {
                Text(alternativa)
                    .font(.title.bold())
                    .foregroundStyle(.primary)
            }
        }
    }
}

// MARK: - Login com a Apple (botão nosso, só com o logo)

final class LoginApple: NSObject, ASAuthorizationControllerDelegate, ASAuthorizationControllerPresentationContextProviding {
    private var aoReceber: ((ContaSocial) -> Void)?
    private var aoFalhar: ((String) -> Void)?

    func entrar(aoReceber: @escaping (ContaSocial) -> Void, aoFalhar: @escaping (String) -> Void) {
        self.aoReceber = aoReceber
        self.aoFalhar = aoFalhar

        let pedido = ASAuthorizationAppleIDProvider().createRequest()
        pedido.requestedScopes = [.fullName, .email]

        let controlador = ASAuthorizationController(authorizationRequests: [pedido])
        controlador.delegate = self
        controlador.presentationContextProvider = self
        controlador.performRequests()
    }

    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
            // Sempre existe uma cena de janela quando a pessoa toca no botão.
            let cena = UIApplication.shared.connectedScenes
                .compactMap { $0 as? UIWindowScene }
                .first!
            return cena.keyWindow ?? cena.windows.first ?? ASPresentationAnchor(windowScene: cena)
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

    func authorizationController(controller: ASAuthorizationController,
                                 didCompleteWithError error: Error) {
        if (error as? ASAuthorizationError)?.code == .canceled { return }
        aoFalhar?("Não foi possível entrar com a Apple. Confira se a capacidade Sign in with Apple está ligada no Xcode e se o aparelho está com o Apple ID conectado.")
    }
}
