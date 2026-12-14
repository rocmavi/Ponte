import SwiftUI

// Contratante escolhe o dia, o horário de início e o de fim.
// É só informação para o intérprete: o único bloqueio é "fim depois do início".
struct DataHorarioView: View {
    let interpreteID: UUID
    @Binding var caminho: NavigationPath
    @Environment(AppStore.self) private var store

    @State private var dia = Date()
    @State private var inicio: Date
    @State private var fim: Date

    init(interpreteID: UUID, caminho: Binding<NavigationPath>) {
        self.interpreteID = interpreteID
        _caminho = caminho
        let calendario = Calendar.current
        let amanha = calendario.date(byAdding: .day, value: 1, to: Date()) ?? Date()
        let nove = calendario.date(bySettingHour: 9, minute: 0, second: 0, of: amanha) ?? amanha
        _dia = State(initialValue: amanha)
        _inicio = State(initialValue: nove)
        _fim = State(initialValue: nove.addingTimeInterval(3600))
    }

    // Junta o dia escolhido com a hora escolhida.
    private func juntar(_ hora: Date) -> Date {
        let calendario = Calendar.current
        let h = calendario.dateComponents([.hour, .minute], from: hora)
        return calendario.date(bySettingHour: h.hour ?? 0, minute: h.minute ?? 0, second: 0, of: dia) ?? dia
    }

    private var inicioCompleto: Date { juntar(inicio) }
    private var fimCompleto: Date { juntar(fim) }
    private var fimDepoisDoInicio: Bool { fimCompleto > inicioCompleto }

    private var duracao: String {
        let minutos = Int(fimCompleto.timeIntervalSince(inicioCompleto) / 60)
        guard minutos > 0 else { return "" }
        if minutos < 60 { return "\(minutos) min" }
        return minutos % 60 == 0 ? "\(minutos / 60) h" : "\(minutos / 60) h \(minutos % 60) min"
    }

    var body: some View {
        let interprete = store.usuario(id: interpreteID)

        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 16) {
                    DatePicker("Dia", selection: $dia, in: Calendar.current.startOfDay(for: Date())...,
                               displayedComponents: .date)
                        .datePickerStyle(.graphical)

                    VStack(spacing: 0) {
                        DatePicker("Início", selection: $inicio, displayedComponents: .hourAndMinute)
                            .padding(.vertical, 8)
                        Divider()
                        DatePicker("Fim", selection: $fim, displayedComponents: .hourAndMinute)
                            .padding(.vertical, 8)
                        Divider()
                    }

                    if !fimDepoisDoInicio {
                        Text("O horário de fim precisa ser depois do início.")
                            .font(.footnote)
                            .foregroundStyle(.red)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    } else {
                        Text("Duração: \(duracao)")
                            .font(.footnote)
                            .foregroundStyle(Tema.textoSecundario)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    if let interprete {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Horários informados por \(interprete.nome)")
                                .font(.footnote.weight(.medium))
                            Text(interprete.resumoDosHorarios)
                                .font(.footnote)
                                .foregroundStyle(Tema.textoSecundario)

                            if fimDepoisDoInicio && !interprete.atendeEm(inicio: inicioCompleto, fim: fimCompleto) {
                                Text("Esse horário está fora do que o intérprete informou. Você ainda pode enviar a solicitação; o intérprete decide se aceita.")
                                    .font(.footnote)
                                    .foregroundStyle(.orange)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }

                Button("Continuar") {
                    caminho.append(RotaAgendamento.revisao(interpreteID, inicioCompleto, fimCompleto))
                }
                    .buttonStyle(PilulaPrincipal())
                    .disabled(!fimDepoisDoInicio)
                    .padding(.top, 8)
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
            }
        }
        .fundoPonte()
        .navigationTitle("Data e horário")
        .toolbar(.hidden, for: .tabBar)
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack {
        DataHorarioView(interpreteID: PreviewDados.interprete.id, caminho: .constant(NavigationPath()))
    }
    .environment(PreviewDados.comContratante())
    .temaPonte()
}
