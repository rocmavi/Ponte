import SwiftUI
import GoogleSignIn

// Ponto de entrada do app.
// Requer iOS 17 ou mais novo (usa @Observable e ContentUnavailableView).
@main
struct PonteApp: App {
    @State private var store = AppStore()

    var body: some Scene {
        WindowGroup {
            RaizView()
                .environment(store)
                .environment(\.locale, Locale(identifier: "pt_BR"))
                .temaPonte()
        }
    }
}

// Decide o que mostrar: telas de entrada (sem conta) ou o app com abas (com conta).
struct RaizView: View {
    @Environment(AppStore.self) private var store
    @State private var caminho = NavigationPath()

    var body: some View {
        Group {
            if store.usuarioAtual != nil {
                MainTabView()
            } else {
                telasDeEntrada
            }
        }
        // Ao entrar ou sair, limpa a pilha de telas para não reabrir telas antigas.
        .onChange(of: store.usuarioAtual?.id) { _, _ in
            caminho = NavigationPath()
        }
    }

    private var telasDeEntrada: some View {
        NavigationStack(path: $caminho) {
            PaginaInicialView()
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(for: RotaEntrada.self) { rota in
                    switch rota {
                    case .entrar:
                        EntrarView(caminho: $caminho)
                    case .criarConta(let papel):
                        CriarContaView(papelInicial: papel, caminho: $caminho)
                    case .esqueciSenha:
                        EsqueciSenhaView()
                    case .cadastro(let papel, let dados):
                        if papel == .contratante {
                            CadastroContratanteView(dados: dados)
                        } else {
                            CadastroInterpreteView(dados: dados)
                        }
                    }
                }
        }
    }
}

// Barra de abas. O contratante vê "Intérpretes"; o intérprete vê "Agendamentos".
struct MainTabView: View {
    @Environment(AppStore.self) private var store
    @State private var aba: Aba = .inicio

    var body: some View {
        if let usuario = store.usuarioAtual {
            let ehContratante = usuario.papel == .contratante

            TabView(selection: $aba) {
                NavigationStack {
                    TelaPrincipalView(usuario: usuario, aba: $aba)
                }
                .tabItem { Label("Início", systemImage: "house") }
                .tag(Aba.inicio)

                abaDaLista(ehContratante: ehContratante)
                    .tabItem {
                        Label(ehContratante ? "Intérpretes" : "Agendamentos",
                              systemImage: ehContratante ? "person.2" : "calendar")
                    }
                    .tag(Aba.lista)

                NavigationStack {
                    ConversasView()
                }
                .tabItem { Label("Conversas", systemImage: "bubble.left.and.bubble.right") }
                .badge(store.totalNaoLidas)   // bolinha vermelha com o número de mensagens novas
                .tag(Aba.conversas)

                NavigationStack {
                    SeuPerfilView(usuario: usuario)
                }
                .tabItem { Label("Perfil", systemImage: "person.crop.circle") }
                .tag(Aba.perfil)
            }
        }
    }

    @ViewBuilder
    private func abaDaLista(ehContratante: Bool) -> some View {
        if ehContratante {
            InterpretesDisponiveisView(irParaInicio: { aba = .inicio })
        } else {
            VerAgendamentosView()
        }
    }
}

#Preview("App completo (contratante)") {
    MainTabView()
        .environment(PreviewDados.comContratante())
        .temaPonte()
}

#Preview("App completo (intérprete)") {
    MainTabView()
        .environment(PreviewDados.comInterprete())
        .temaPonte()
}

#Preview("App completo (contratante, escuro)") {
    MainTabView()
        .environment(PreviewDados.comContratante())
        .temaPonte()
        .preferredColorScheme(.dark)
}

#Preview("App completo (intérprete, escuro)") {
    MainTabView()
        .environment(PreviewDados.comInterprete())
        .temaPonte()
        .preferredColorScheme(.dark)
}
