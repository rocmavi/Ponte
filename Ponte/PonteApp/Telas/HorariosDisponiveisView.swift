import SwiftUI

// Tela "Meus horários" do intérprete (abre pela Agenda): aparecer na lista e em quais dias e horários atende (vários horários por dia).
// Os contratantes veem "Disponível agora" quando o horário de hoje cobre a hora atual.
// É uma informação; não bloqueia solicitações.
struct HorariosDisponiveisView: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        List {
            if let usuario = store.usuarioAtual {
                let livre = store.estaDisponivel(usuario, em: Date())

                Section {
                    Toggle("Aparece na lista", isOn: Binding(
                        get: { usuario.disponivel },
                        set: { novo in store.atualizarUsuarioAtual { $0.disponivel = novo } }
                    ))
                    .listRowBackground(Tema.superficie)

                    HStack {
                        Text("Agora")
                        Spacer()
                        Etiqueta(texto: livre ? "Disponível agora" : "Indisponível agora",
                                 cor: livre ? Tema.sucesso : Color.secondary)
                    }
                    .listRowBackground(Tema.superficie)
                } footer: {
                    Text("Desligado, você some da lista dos solicitantes. Ligado, aparece como disponível nos dias e horários abaixo.")
                }

                ForEach(DisponibilidadeDia.ordemDosDias, id: \.self) { dia in
                    let faixas = usuario.faixas(do: dia)
                    Section {
                        ForEach(faixas) { faixa in
                            linhaDaFaixa(faixa)
                        }
                        .listRowBackground(Tema.superficie)

                        Button {
                            adicionarFaixa(dia: dia, depoisDe: faixas.last)
                        } label: {
                            Label("Adicionar horário", systemImage: "plus.circle.fill")
                        }
                        .listRowBackground(Tema.superficie)
                    } header: {
                        Text(DisponibilidadeDia.nomes[dia])
                    } footer: {
                        if faixas.isEmpty {
                            Text("Sem atendimento neste dia.")
                        }
                    }
                }

                Section {
                    Text("O solicitante vê esses horários ao fazer a solicitação. Quem decide se aceita é você.")
                        .font(.footnote)
                        .foregroundStyle(Tema.textoSecundario)
                        .listRowBackground(Color.clear)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .fundoPonte()
        .navigationTitle("Meus horários")
        .navigationBarTitleDisplayMode(.inline)
    }

    // Uma faixa: "Das [início] às [fim]" e o botão de apagar.
    @ViewBuilder
    private func linhaDaFaixa(_ faixa: DisponibilidadeDia) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                Text("Das")
                DatePicker("Início", selection: horaBinding(faixa.id, inicio: true),
                           displayedComponents: .hourAndMinute)
                    .labelsHidden()
                Text("às")
                DatePicker("Fim", selection: horaBinding(faixa.id, inicio: false),
                           displayedComponents: .hourAndMinute)
                    .labelsHidden()
                Spacer()
                Button(role: .destructive) {
                    apagarFaixa(faixa.id)
                } label: {
                    Image(systemName: "trash")
                }
                .buttonStyle(.borderless)
                .accessibilityLabel("Apagar horário")
            }
            if faixa.fim <= faixa.inicio {
                Text("O fim precisa ser depois do início.")
                    .font(.footnote)
                    .foregroundStyle(Color.orange)
            }
        }
    }

    private func alterar(_ id: UUID, _ mudanca: @escaping (inout DisponibilidadeDia) -> Void) {
        store.atualizarUsuarioAtual { u in
            if let i = u.horarios.firstIndex(where: { $0.id == id }) {
                mudanca(&u.horarios[i])
            }
        }
    }

    private func apagarFaixa(_ id: UUID) {
        store.atualizarUsuarioAtual { $0.horarios.removeAll { $0.id == id } }
    }

    // Nova faixa: começa onde a última terminou (ou 09:00 às 18:00 se o dia está vazio).
    private func adicionarFaixa(dia: Int, depoisDe ultima: DisponibilidadeDia?) {
        var inicio = 9 * 60
        var fim = 18 * 60
        if let ultima {
            inicio = min(ultima.fim, 22 * 60)
            fim = min(inicio + 60, 23 * 60 + 59)
        }
        store.atualizarUsuarioAtual {
            $0.horarios.append(DisponibilidadeDia(diaDaSemana: dia, ativo: true, inicio: inicio, fim: fim))
        }
    }

    private func data(deMinutos minutos: Int) -> Date {
        Calendar.current.date(bySettingHour: minutos / 60, minute: minutos % 60, second: 0, of: Date()) ?? Date()
    }

    private func horaBinding(_ id: UUID, inicio: Bool) -> Binding<Date> {
        Binding(
            get: {
                let faixa = store.usuarioAtual?.horarios.first { $0.id == id }
                return data(deMinutos: (inicio ? faixa?.inicio : faixa?.fim) ?? 9 * 60)
            },
            set: { novaData in
                let c = Calendar.current.dateComponents([.hour, .minute], from: novaData)
                let minutos = (c.hour ?? 0) * 60 + (c.minute ?? 0)
                alterar(id) { if inicio { $0.inicio = minutos } else { $0.fim = minutos } }
            }
        )
    }
}

#Preview {
    NavigationStack { HorariosDisponiveisView() }
        .environment(PreviewDados.comInterprete())
        .temaPonte()
}
