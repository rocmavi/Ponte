import SwiftUI
#if canImport(GoogleSignIn)
import GoogleSignIn
#endif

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
                #if canImport(GoogleSignIn)
                .onOpenURL { url in
                    GIDSignIn.sharedInstance.handle(url)
                }
                #endif
        }
    }
}

// Decide o que mostrar: telas de entrada (sem conta) ou o app com abas (com conta).
struct RaizView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.scenePhase) private var fase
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
        // Aviso discreto quando a nuvem (iCloud) não está funcionando.
        .safeAreaInset(edge: .top, spacing: 0) {
            if let aviso = store.avisoNuvem {
                Text(aviso)
                    .font(.footnote)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    .padding(.horizontal, 12)
                    .background(Color.orange.opacity(0.25))
            }
        }
        // Com o app aberto, sincroniza com a nuvem a cada 5 segundos.
        .task(id: fase) {
            guard fase == .active else { return }
            while !Task.isCancelled {
                // A sincronização roda em uma tarefa solta: se a tela mudar de estado (ativa/inativa)
                // no meio, o download não é cancelado e não aparece "Operation was cancelled".
                await Task { await store.sincronizar() }.value
                try? await Task.sleep(for: .seconds(5))
            }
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

// Barra de abas. Contratante: Agendamentos e Intérpretes. Intérprete: Solicitações e Agenda.
struct MainTabView: View {
    @Environment(AppStore.self) private var store
    @State private var aba: Aba = .inicio

    var body: some View {
        if let usuario = store.usuarioAtual {
            let ehContratante = usuario.papel == .contratante

            // Duas abas para os dois tipos de usuário. O perfil abre em um sheet pela foto.
            let solicitacoesPendentes = store.agendamentos(doInterprete: usuario.id)
                .filter { $0.status == .pendente }.count

            TabView(selection: $aba) {
                NavigationStack {
                    TelaPrincipalView(usuario: usuario)
                }
                .tabItem {
                    Label(ehContratante ? "Agendamentos" : "Solicitações",
                          systemImage: ehContratante ? "doc.text" : "tray.full")
                }
                .badge(ehContratante ? 0 : solicitacoesPendentes)   // bolinha: solicitações esperando resposta
                .tag(Aba.inicio)

                abaDaLista(ehContratante: ehContratante)
                    .tabItem {
                        Label(ehContratante ? "Intérpretes" : "Agenda",
                              systemImage: ehContratante ? "person.2" : "calendar")
                    }
                    .tag(Aba.lista)
            }
        }
    }

    @ViewBuilder
    private func abaDaLista(ehContratante: Bool) -> some View {
        if ehContratante {
            InterpretesDisponiveisView(irParaInicio: { aba = .inicio })
        } else {
            AgendaView()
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
