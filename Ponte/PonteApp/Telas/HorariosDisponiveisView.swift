import SwiftUI

// O intérprete informa em quais dias e horários costuma atender.
// É uma informação para o contratante; não bloqueia pedidos.
struct HorariosDisponiveisView: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        List {
            if let usuario = store.usuarioAtual {
                Section {
                    ForEach(usuario.horarios) { dia in
                        VStack(alignment: .leading, spacing: 8) {
                            Toggle(DisponibilidadeDia.nomes[dia.diaDaSemana], isOn: Binding(
                                get: { dia.ativo },
                                set: { novo in alterar(dia.diaDaSemana) { $0.ativo = novo } }
                            ))

                            if dia.ativo {
                                DatePicker("Início", selection: horaBinding(dia.diaDaSemana, inicio: true),
                                           displayedComponents: .hourAndMinute)
                                DatePicker("Fim", selection: horaBinding(dia.diaDaSemana, inicio: false),
                                           displayedComponents: .hourAndMinute)
                            }
                        }
                    }
                } footer: {
                    Text("O contratante vê esses horários ao fazer o pedido. Quem decide se aceita é você.")
                }
            }
        }
        .navigationTitle("Horários")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func alterar(_ diaDaSemana: Int, _ mudanca: @escaping (inout DisponibilidadeDia) -> Void) {
        store.atualizarUsuarioAtual { u in
            if let i = u.horarios.firstIndex(where: { $0.diaDaSemana == diaDaSemana }) {
                mudanca(&u.horarios[i])
            }
        }
    }

    private func data(deMinutos minutos: Int) -> Date {
        Calendar.current.date(bySettingHour: minutos / 60, minute: minutos % 60, second: 0, of: Date()) ?? Date()
    }

    private func horaBinding(_ diaDaSemana: Int, inicio: Bool) -> Binding<Date> {
        Binding(
            get: {
                let dia = store.usuarioAtual?.horarios.first { $0.diaDaSemana == diaDaSemana }
                return data(deMinutos: (inicio ? dia?.inicio : dia?.fim) ?? 9 * 60)
            },
            set: { novaData in
                let c = Calendar.current.dateComponents([.hour, .minute], from: novaData)
                let minutos = (c.hour ?? 0) * 60 + (c.minute ?? 0)
                alterar(diaDaSemana) { if inicio { $0.inicio = minutos } else { $0.fim = minutos } }
            }
        )
    }
}

#Preview {
    NavigationStack { HorariosDisponiveisView() }
        .environment(PreviewDados.comInterprete())
        .temaPonte()
}
