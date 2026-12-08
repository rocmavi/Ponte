import SwiftUI

// Tela principal (wireframe "Tela principal"): saudação, avatar no canto e dois cartões.
struct TelaPrincipalView: View {
    let usuario: Usuario
    @Binding var aba: Aba
    @Environment(AppStore.self) private var store

    private var primeiroNome: String {
        usuario.nome.split(separator: " ").first.map(String.init) ?? usuario.nome
    }

    private var ehContratante: Bool { usuario.papel == .contratante }

    // Contratante: próximo atendimento marcado por ele.
    private var proximoAgendamento: Agendamento? {
        store.agendamentos(doContratante: usuario.id).first { $0.inicio > Date() }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Olá, \(primeiroNome)")
                            .font(.largeTitle.bold())
                        Text(ehContratante ? "Encontre um intérprete" : "Veja seus atendimentos")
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

        CartaoArea {
            VStack(alignment: .leading, spacing: 6) {
                Text("Próximo atendimento").font(.headline)
                if let proximo = proximoAgendamento {
                    Text(store.usuario(id: proximo.interpreteID)?.nome ?? "Intérprete")
                    Text("\(proximo.inicio.textoDia), \(proximo.inicio.textoHora)")
                        .foregroundStyle(.secondary)
                } else {
                    Text("Nenhum agendamento ainda").foregroundStyle(.secondary)
                }
            }
        }
    }

    @ViewBuilder
    private var cartoesDoInterprete: some View {
        Button { aba = .lista } label: {
            CartaoArea {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Agendamentos").font(.headline)
                    Text("\(store.agendamentos(doInterprete: usuario.id).count) no total")
                        .foregroundStyle(.secondary)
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
