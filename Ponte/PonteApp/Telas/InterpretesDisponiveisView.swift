import SwiftUI

// Tela "Ver intérpretes disponíveis" (aba do contratante).
// Esta tela também guarda a pilha de navegação do fluxo de agendamento:
// perfil do intérprete > data e horário > revisão > confirmação.
struct InterpretesDisponiveisView: View {
    let irParaInicio: () -> Void
    @Environment(AppStore.self) private var store
    @State private var caminho = NavigationPath()

    var body: some View {
        NavigationStack(path: $caminho) {
            ScrollView {
                LazyVStack(spacing: 16) {
                    if store.interpretesDisponiveis.isEmpty {
                        ContentUnavailableView("Nenhum intérprete disponível",
                                               systemImage: "person.2",
                                               description: Text("Volte mais tarde."))
                    }

                    ForEach(store.interpretesDisponiveis) { interprete in
                        NavigationLink(value: RotaAgendamento.perfilInterprete(interprete.id)) {
                            CartaoArea {
                                HStack(spacing: 14) {
                                    FotoDoUsuario(usuario: interprete, tamanho: 56)
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(interprete.nome).font(.headline)
                                        Text(interprete.linguas).foregroundStyle(.secondary)
                                        if !interprete.areasDeAtuacao.isEmpty {
                                            Text(interprete.areasDeAtuacao)
                                                .font(.footnote)
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                    Spacer()
                                    Text("Disponível")
                                        .font(.caption)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(Capsule().fill(Tema.sucesso.opacity(0.15)))
                                        .foregroundStyle(Tema.sucesso)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(20)
            }
            .navigationTitle("Intérpretes disponíveis")
            .navigationDestination(for: RotaAgendamento.self) { rota in
                switch rota {
                case .perfilInterprete(let id):
                    PerfilInterpreteView(interpreteID: id)
                case .dataHorario(let id):
                    DataHorarioView(interpreteID: id, caminho: $caminho)
                case .revisao(let id, let inicio, let fim):
                    RevisaoView(interpreteID: id, inicio: inicio, fim: fim, caminho: $caminho)
                case .confirmado(let agendamentoID):
                    AgendamentoConfirmadoView(agendamentoID: agendamentoID, voltar: voltarAoInicio)
                }
            }
        }
    }

    private func voltarAoInicio() {
        caminho = NavigationPath()
        irParaInicio()
    }
}

#Preview {
    InterpretesDisponiveisView(irParaInicio: {})
        .environment(PreviewDados.comContratante())
        .temaPonte()
}
