import SwiftUI

// Segunda etapa do cadastro do contratante: dados do perfil.
struct CadastroContratanteView: View {
    let dados: DadosBasicos
    @Environment(AppStore.self) private var store

    @State private var nome: String
    @State private var email: String
    @State private var organizacao = ""
    @State private var tipo = "Empresa"
    @State private var telefone = ""
    @State private var cidade = ""
    @State private var redesSociais = ""
    @State private var portfolio = ""
    @State private var mensagemDeErro: String?

    private let tipos = ["Empresa", "Escola ou faculdade", "Eventos", "Pessoa física"]

    init(dados: DadosBasicos) {
        self.dados = dados
        _nome = State(initialValue: dados.nome)
        _email = State(initialValue: dados.email)
    }

    // Telefone e cidade são obrigatórios; ajuste conforme o time decidir.
    private var podeConcluir: Bool {
        !telefone.trimmingCharacters(in: .whitespaces).isEmpty
            && !cidade.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 0) {
                    LinhaCampo(titulo: "Nome", texto: $nome, placeholder: "Seu nome")
                    LinhaCampo(titulo: "E-mail", texto: $email,
                               placeholder: "nome@email.com", teclado: .emailAddress)
                    LinhaCampo(titulo: "Organização", texto: $organizacao,
                               placeholder: "Nome da empresa ou escola")
                    LinhaEscolha(titulo: "Tipo", opcoes: tipos, selecao: $tipo)
                    LinhaCampo(titulo: "Telefone", texto: $telefone,
                               placeholder: "(00) 90000-0000", teclado: .phonePad)
                    LinhaCampo(titulo: "Cidade", texto: $cidade, placeholder: "Sua cidade")
                    LinhaCampo(titulo: "Redes sociais", texto: $redesSociais,
                               placeholder: "@usuario, link do LinkedIn (opcional)")
                    LinhaCampo(titulo: "Portfólio", texto: $portfolio,
                               placeholder: "Link do site ou Drive (opcional)", teclado: .URL)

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
        .navigationTitle("Cadastro do solicitante")
        .navigationBarTitleDisplayMode(.large)
        .alertaDeErro($mensagemDeErro)
    }

    private func concluir() {
        do {
            try store.criarConta(Usuario(papel: .contratante,
                                         nome: nome,
                                         email: email,
                                         senhaHash: dados.senhaHash,
                                         provedor: dados.provedor,
                                         provedorID: dados.provedorID,
                                         telefone: telefone,
                                         cidade: cidade,
                                         organizacao: organizacao,
                                         tipoContratante: tipo,
                                         redesSociais: redesSociais,
                                         portfolio: portfolio.trimmingCharacters(in: .whitespaces).isEmpty ? nil : portfolio))
        } catch {
            mensagemDeErro = error.localizedDescription
        }
    }
}

#Preview {
    NavigationStack { CadastroContratanteView(dados: PreviewDados.dadosDoCadastro) }
        .environment(PreviewDados.semLogin())
        .temaPonte()
}
