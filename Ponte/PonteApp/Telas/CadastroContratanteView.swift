import SwiftUI

struct CadastroContratanteView: View {
    let nome: String
    let email: String
    let senhaHash: String
    @Environment(AppStore.self) private var store

    @State private var organizacao = ""
    @State private var tipo = ""
    @State private var telefone = ""
    @State private var cidade = ""

    private var podeConcluir: Bool {
        !telefone.trimmingCharacters(in: .whitespaces).isEmpty
            && !cidade.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 0) {
                    LinhaCampo(titulo: "Organização", texto: $organizacao, placeholder: "Nome da empresa ou escola")
                    LinhaCampo(titulo: "Telefone", texto: $telefone,
                               placeholder: "(00) 90000-0000", teclado: .phonePad)
                    LinhaCampo(titulo: "Cidade", texto: $cidade, placeholder: "Sua cidade")
                    LinhaCampo(titulo: "Tipo", texto: $tipo, placeholder: "Empresa ou Pessoa fisica")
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
        .navigationTitle("Cadastro do contratante")
        .navigationBarTitleDisplayMode(.large)
    }

    private func concluir() {
        store.criarConta(Usuario(papel: .contratante,
                                 nome: nome,
                                 senhaHash: senhaHash,
                                 email: email,
                                 telefone: telefone,
                                 cidade: cidade,
                                 organizacao: organizacao,
                                 tipoContratante: tipo))
    }
}
