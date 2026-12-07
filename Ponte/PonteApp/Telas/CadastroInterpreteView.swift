import SwiftUI

struct CadastroInterpreteView: View {
    let nome: String
    let email: String
    let senhaHash: String
    @Environment(AppStore.self) private var store

    @State private var telefone = ""
    @State private var cidade = ""
    @State private var linguas = ""
    @State private var formacao = ""

    private var podeConcluir: Bool {
        !telefone.trimmingCharacters(in: .whitespaces).isEmpty
            && !cidade.trimmingCharacters(in: .whitespaces).isEmpty
            && !linguas.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 0) {
                    LinhaCampo(titulo: "Telefone", texto: $telefone,
                               placeholder: "(00) 90000-0000", teclado: .phonePad)
                    LinhaCampo(titulo: "Cidade", texto: $cidade, placeholder: "Sua cidade")
                    LinhaCampo(titulo: "Línguas", texto: $linguas, placeholder: "Libras, Inglês")
                    LinhaCampo(titulo: "Formação", texto: $formacao,
                               placeholder: "Formação ou certificação")
                }
                .padding(.horizontal, 20)
                .padding(.top, 24)
            }

            Button("Concluir cadastro", action: concluir)
                .buttonStyle(PilulaAzul())
                .disabled(!podeConcluir)
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
        }
        .navigationTitle("Cadastro do intérprete")
        .navigationBarTitleDisplayMode(.large)
    }

    private func concluir() {
        store.criarConta(Usuario(papel: .interprete,
                                 nome: nome,
                                 senhaHash: senhaHash,
                                 email: email,
                                 telefone: telefone,
                                 cidade: cidade,
                                 linguas: linguas,
                                 formacao: formacao))
    }
}
