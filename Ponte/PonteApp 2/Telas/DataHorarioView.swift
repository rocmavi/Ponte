import SwiftUI

// Tela "Escolher data e horário": calendário e hora do atendimento.
struct DataHorarioView: View {
    let interpreteID: UUID
    @Binding var caminho: NavigationPath

    @State private var dia = Date()
    @State private var hora = Calendar.current.date(bySettingHour: 14, minute: 0, second: 0, of: Date()) ?? Date()

    // Junta o dia (calendário) com a hora escolhida.
    private var inicio: Date {
        let calendario = Calendar.current
        let d = calendario.dateComponents([.year, .month, .day], from: dia)
        let h = calendario.dateComponents([.hour, .minute], from: hora)
        let juntos = DateComponents(year: d.year, month: d.month, day: d.day,
                                    hour: h.hour, minute: h.minute)
        return calendario.date(from: juntos) ?? dia
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 16) {
                    DatePicker("Dia", selection: $dia, in: Date()..., displayedComponents: .date)
                        .datePickerStyle(.graphical)

                    Divider()

                    DatePicker("Horário", selection: $hora, displayedComponents: .hourAndMinute)
                }
                .padding(.horizontal, 20)
            }

            Button("Continuar") {
                caminho.append(RotaAgendamento.revisao(interpreteID, inicio))
            }
            .buttonStyle(PilulaPrincipal())
            .padding(.horizontal, 20)
            .padding(.bottom, 12)
        }
        .navigationTitle("Data e horário")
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
