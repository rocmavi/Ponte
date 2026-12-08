import SwiftUI
import AuthenticationServices
#if canImport(GoogleSignIn)
import GoogleSignIn
#endif

// Botões "Continuar com..." usados nas telas Entrar e Criar conta.
//
// Apple (iCloud): funciona com o código abaixo. Falta só ligar a capacidade
//   "Sign in with Apple" em Signing & Capabilities no Xcode.
// Google (Gmail): o código só é usado depois de adicionar o pacote GoogleSignIn
//   (Swift Package) e configurar o ID do cliente. Sem isso, o botão mostra um aviso.
// LinkedIn: precisa de um servidor para concluir o login com segurança.
//   Por enquanto o botão mostra um aviso.
struct BotoesLoginSocial: View {
    let aoReceber: (ContaSocial) -> Void
    let aoFalhar: (String) -> Void
    @Environment(\.colorScheme) private var esquema

    var body: some View {
        VStack(spacing: 12) {
            SignInWithAppleButton(.continue) { pedido in
                pedido.requestedScopes = [.fullName, .email]
            } onCompletion: { resultado in
                tratarApple(resultado)
            }
            .signInWithAppleButtonStyle(esquema == .dark ? .white : .black)
            .frame(height: 50)
            .clipShape(Capsule())

            BotaoSocial(titulo: "Continuar com o Gmail", letra: "G", acao: entrarComGoogle)
            BotaoSocial(titulo: "Continuar com o LinkedIn", letra: "in", acao: entrarComLinkedIn)
        }
    }

    // MARK: - Apple

    private func tratarApple(_ resultado: Result<ASAuthorization, Error>) {
        switch resultado {
        case .success(let autorizacao):
            guard let credencial = autorizacao.credential as? ASAuthorizationAppleIDCredential else {
                aoFalhar("Não foi possível ler a conta da Apple.")
                return
            }
            // A Apple só devolve nome e e-mail na primeira vez que a pessoa autoriza.
            let nome = PersonNameComponentsFormatter().string(from: credencial.fullName ?? PersonNameComponents())
            aoReceber(ContaSocial(provedor: .apple,
                                  id: credencial.user,
                                  email: credencial.email ?? "",
                                  nome: nome))
        case .failure(let erro):
            if (erro as? ASAuthorizationError)?.code == .canceled { return }
            aoFalhar("Não foi possível entrar com a Apple. Confira se a capacidade Sign in with Apple está ligada no Xcode e se o aparelho está com o Apple ID conectado.")
        }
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

private struct BotaoSocial: View {
    let titulo: String
    let letra: String
    let acao: () -> Void

    var body: some View {
        Button(action: acao) {
            HStack(spacing: 10) {
                Text(letra)
                    .font(.headline.bold())
                    .frame(width: 24)
                Text(titulo)
                    .font(.body.weight(.medium))
            }
            .foregroundStyle(.primary)
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .overlay(Capsule().strokeBorder(Color.secondary.opacity(0.4), lineWidth: 1))
        }
    }
}
