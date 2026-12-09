import SwiftUI

// Tela principal: saudação, foto no canto (menu) e cartões.
// Contratante: "Encontrar intérprete" e "Meus pedidos". Intérprete: pedidos recebidos e perfil.
struct TelaPrincipalView: View {
    let usuario: Usuario
    @Binding var aba: Aba
    @Environment(AppStore.self) private var store

    private var primeiroNome: String {
        usuario.nome.split(separator: " ").first.map(String.init) ?? usuario.nome
    }

    private var ehContratante: Bool { usuario.papel == .contratante }

    private var pedidosPendentes: Int {
        store.agendamentos(doInterprete: usuario.id).filter { $0.status == .pendente }.count
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Olá, \(primeiroNome)")
                            .font(.largeTitle.bold())
                        Text(ehContratante ? "Encontre um intérprete" : "Veja seus pedidos")
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    // Tocar na foto abre o menu com "Meu perfil" e "Sair".
                    Menu {
                        Button { aba = .perfil } label: {
                            Label("Meu perfil", systemImage: "person.crop.circle")
                        }
                        Button(role: .destructive) { store.sair() } label: {
                            Label("Sair", systemImage: "rectangle.portrait.and.arrow.right")
                        }
                    } label: {
                        FotoDoUsuario(usuario: usuario, tamanho: 72)
                    }
                }

                if ehContratante {
                    cartoesDoContratante
                } else {
                    cartoesDoInterprete
                }
            }
            .padding(20)
        }
        .toolbar(.hidden, for: .navigationBar)
    }

    // MARK: - Contratante

    @ViewBuilder
    private var cartoesDoContratante: some View {
        Button { aba = .lista } label: {
            CartaoArea {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Encontrar intérprete").font(.headline)
                    Text("\(store.interpretesDisponiveis.count) disponíveis na lista")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .buttonStyle(.plain)

        VStack(alignment: .leading, spacing: 12) {
            Text("Meus pedidos").font(.headline)

            let pedidos = store.agendamentos(doContratante: usuario.id)
            if pedidos.isEmpty {
                CartaoArea {
                    Text("Nenhum pedido ainda").foregroundStyle(.secondary)
                }
            } else {
                ForEach(pedidos) { pedido in
                    if pedido.status == .aceito {
                        NavigationLink {
                            ChatView(agendamentoID: pedido.id)
                        } label: {
                            cartaoDoPedido(pedido, abreConversa: true)
                        }
                        .buttonStyle(.plain)
                    } else {
                        cartaoDoPedido(pedido, abreConversa: false)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func cartaoDoPedido(_ pedido: Agendamento, abreConversa: Bool) -> some View {
        CartaoArea {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(store.usuario(id: pedido.interpreteID)?.nome ?? "Intérprete")
                        .font(.headline)
                    Spacer()
                    EtiquetaDeStatus(status: pedido.status)
                    BolinhaDeNovas(quantidade: store.naoLidas(agendamentoID: pedido.id))
                }
                Text(pedido.inicio.textoDia).foregroundStyle(.secondary)
                Text(pedido.textoPeriodo).foregroundStyle(.secondary)
                if abreConversa {
                    Label("Abrir conversa", systemImage: "bubble.left.and.bubble.right")
                        .font(.subheadline)
                        .foregroundStyle(Tema.destaque)
                        .padding(.top, 2)
                }
            }
        }
    }

    // MARK: - Intérprete

    @ViewBuilder
    private var cartoesDoInterprete: some View {
        Button { aba = .lista } label: {
            CartaoArea {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Agendamentos").font(.headline)
                    Text(pedidosPendentes == 0
                         ? "Nenhum pedido esperando resposta"
                         : "\(pedidosPendentes) esperando a sua resposta")
                        .foregroundStyle(pedidosPendentes == 0 ? Color.secondary : Color.orange)
                }
            }
        }
        .buttonStyle(.plain)

        Button { aba = .perfil } label: {
            CartaoArea {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Seu perfil na lista").font(.headline)
                    Text(usuario.disponivel ? "Visível para contratantes" : "Oculto para contratantes")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .buttonStyle(.plain)
    }
}

#Preview("Contratante") {
    NavigationStack {
        TelaPrincipalView(usuario: PreviewDados.contratante, aba: .constant(.inicio))
    }
    .environment(PreviewDados.comContratante())
    .temaPonte()
}

#Preview("Intérprete") {
    NavigationStack {
        TelaPrincipalView(usuario: PreviewDados.interprete, aba: .constant(.inicio))
    }
    .environment(PreviewDados.comInterprete())
    .temaPonte()
}
