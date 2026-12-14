import SwiftUI

// Segunda etapa do cadastro do intérprete: dados do perfil.
struct CadastroInterpreteView: View {
    let dados: DadosBasicos
    @Environment(AppStore.self) private var store

    @State private var nome: String
    @State private var email: String
    @State private var telefone = ""
    @State private var cidade = ""
    @State private var linguas = "Libras"
    @State private var formacao = ""
    @State private var redesSociais = ""
    @State private var portfolio = ""
    @State private var areasDeAtuacao = ""
    @State private var mensagemDeErro: String?

    init(dados: DadosBasicos) {
        self.dados = dados
        _nome = State(initialValue: dados.nome)
        _email = State(initialValue: dados.email)
    }

    // Telefone, cidade e línguas são obrigatórios; ajuste conforme o time decidir.
    private var podeConcluir: Bool {
        !telefone.trimmingCharacters(in: .whitespaces).isEmpty
            && !cidade.trimmingCharacters(in: .whitespaces).isEmpty
            && !linguas.trimmingCharacters(in: .whitespaces).isEmpty
            && !areasDeAtuacao.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 0) {
                    LinhaCampo(titulo: "Nome", texto: $nome, placeholder: "Seu nome")
                    LinhaCampo(titulo: "E-mail", texto: $email,
                               placeholder: "nome@email.com", teclado: .emailAddress)
                    LinhaCampo(titulo: "Telefone", texto: $telefone,
                               placeholder: "(00) 90000-0000", teclado: .phonePad)
                    LinhaCampo(titulo: "Cidade", texto: $cidade, placeholder: "Sua cidade")
                    LinhaCampo(titulo: "Línguas", texto: $linguas, placeholder: "Libras, Inglês")
                    LinhaCampo(titulo: "Formação", texto: $formacao,
                               placeholder: "Formação ou certificação")
                    LinhaCampo(titulo: "Redes sociais", texto: $redesSociais,
                               placeholder: "@usuario, link do LinkedIn")
                    LinhaCampo(titulo: "Portfólio", texto: $portfolio,
                               placeholder: "Link do site, Drive ou Behance (opcional)", teclado: .URL)
                    CampoDeAreas(texto: $areasDeAtuacao)

                Button("Concluir cadastro", action: concluir)
                    .buttonStyle(PilulaPrincipal())
                    .disabled(!podeConcluir)
                    .padding(.top, 8)
                }
                .padding(.horizontal, 20)
                .padding(.top, 24)
            }
        }
        .fundoPonte()
        .navigationTitle("Cadastro do intérprete")
        .navigationBarTitleDisplayMode(.large)
        .alertaDeErro($mensagemDeErro)
    }

    private func concluir() {
        do {
            try store.criarConta(Usuario(papel: .interprete,
                                         nome: nome,
                                         email: email,
                                         senhaHash: dados.senhaHash,
                                         provedor: dados.provedor,
                                         provedorID: dados.provedorID,
                                         telefone: telefone,
                                         cidade: cidade,
                                         linguas: linguas,
                                         formacao: formacao,
                                         redesSociais: redesSociais,
                                         areasDeAtuacao: areasDeAtuacao,
                                         portfolio: portfolio.trimmingCharacters(in: .whitespaces).isEmpty ? nil : portfolio))
        } catch {
            mensagemDeErro = error.localizedDescription
        }
    }
}

#Preview {
    NavigationStack { CadastroInterpreteView(dados: PreviewDados.dadosDoCadastro) }
        .environment(PreviewDados.semLogin())
        .temaPonte()
}
