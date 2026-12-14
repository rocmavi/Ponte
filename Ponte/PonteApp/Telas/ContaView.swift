import SwiftUI

// Botão vermelho em formato de pílula (mesmo tamanho do botão principal).
struct PilulaPerigo: ButtonStyle {
    @Environment(\.isEnabled) private var habilitado

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.medium))
            .foregroundStyle(Color.red)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(Capsule().fill(Color.red.opacity(0.15)))
            .opacity(habilitado ? (configuration.isPressed ? 0.8 : 1) : 0.4)
    }
}

// "Excluir conta" com o aviso de confirmação no meio da tela.
struct BotaoExcluirConta: View {
    var comoPilula = false
    @Environment(AppStore.self) private var store
    @State private var confirmando = false
    @State private var excluindo = false
    @State private var mensagemDeErro: String?

    var body: some View {
        Button(role: .destructive) {
            confirmando = true
        } label: {
            if excluindo {
                ProgressView()
            } else {
                Text("Excluir conta")
            }
        }
        .modifier(EstiloDoBotaoExcluir(comoPilula: comoPilula))
        .disabled(excluindo)
        .alert("Tem certeza que quer excluir a conta?", isPresented: $confirmando) {
            Button("Excluir conta", role: .destructive) {
                excluindo = true
                Task {
                    let apagou = await store.excluirContaAtual()
                    excluindo = false
                    if !apagou {
                        mensagemDeErro = "Não foi possível excluir agora. Confira a internet e o iCloud e tente de novo."
                    }
                }
            }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("Seu perfil e seus agendamentos serão apagados. Isso não pode ser desfeito.")
        }
        .alertaDeErro($mensagemDeErro)
    }
}

private struct EstiloDoBotaoExcluir: ViewModifier {
    let comoPilula: Bool

    func body(content: Content) -> some View {
        if comoPilula {
            content.buttonStyle(PilulaPerigo())
        } else {
            content
        }
    }
}

// Botão redondo "X" que fecha o sheet.
struct BotaoFechar: View {
    let acao: () -> Void

    var body: some View {
        Button(action: acao) {
            Image(systemName: "xmark")
        }
        .accessibilityLabel("Fechar")
    }
}

// Sheet que abre ao tocar na foto da tela inicial.
// Segue o visual dos Ajustes do iPhone: um cartão com a foto e o nome e, abaixo, a lista de opções.
// Duas opções: Perfil (ver e editar, finalizar sessão) e Configuração (excluir conta).
struct ContaView: View {
    let fechar: () -> Void
    @Environment(AppStore.self) private var store

    var body: some View {
        NavigationStack {
            if let usuario = store.usuarioAtual {
                List {
                    Section {
                        NavigationLink {
                            SeuPerfilView(usuario: usuario,
                                          comExclusao: false,
                                          aoFinalizarSessao: {
                                              fechar()
                                              store.sair()
                                          },
                                          fechar: fechar)
                        } label: {
                            HStack(spacing: 14) {
                                FotoDoUsuario(usuario: usuario, tamanho: 60)
                                    .clipShape(Circle())
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(usuario.nome)
                                        .font(.title3.weight(.semibold))
                                    Text("Perfil, foto e dados")
                                        .font(.subheadline)
                                        .foregroundStyle(Tema.textoSecundario)
                                }
                            }
                            .padding(.vertical, 6)
                        }
                    }
                    .listRowBackground(Tema.superficie)

                    Section {
                        NavigationLink {
                            ConfiguracaoView(fechar: fechar)
                        } label: {
                            LinhaDeAjuste(titulo: "Configuração", simbolo: "gearshape.fill", cor: .gray)
                        }
                    }
                    .listRowBackground(Tema.superficie)
                }
                .scrollContentBackground(.hidden)
                .background(Tema.fundoAgrupado.ignoresSafeArea())
                .navigationTitle("Conta")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) { BotaoFechar(acao: fechar) }
                }
            }
        }
    }
}

// Linha no estilo dos Ajustes do iPhone: ícone branco num quadrado colorido e o título.
struct LinhaDeAjuste: View {
    let titulo: String
    let simbolo: String
    var cor: Color = .gray

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: simbolo)
                .font(.system(size: 16))
                .foregroundStyle(.white)
                .frame(width: 30, height: 30)
                .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(cor))
            Text(titulo)
        }
    }
}

// Segunda opção do sheet.
struct ConfiguracaoView: View {
    let fechar: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            BotaoExcluirConta(comoPilula: true)
            Spacer()
        }
        .padding(20)
        .fundoPonte()
        .navigationTitle("Configuração")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) { BotaoFechar(acao: fechar) }
        }
    }
}

#Preview("Conta") {
    ContaView(fechar: {})
        .environment(PreviewDados.comContratante())
        .temaPonte()
}

#Preview("Configuração") {
    NavigationStack { ConfiguracaoView(fechar: {}) }
        .environment(PreviewDados.comContratante())
        .temaPonte()
}
