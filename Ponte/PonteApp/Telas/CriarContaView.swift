import SwiftUI

// Primeira etapa do cadastro: tipo de cadastro, nome, e-mail e senha (ou login social).
// Depois segue para o cadastro do perfil (contratante ou intérprete).
struct CriarContaView: View {
    @Binding var caminho: NavigationPath
    @Environment(AppStore.self) private var store

    @State private var papel: PapelUsuario
    @State private var nome = ""
    @State private var email = ""
    @State private var senha = ""
    @State private var confirmacao = ""
    @State private var mensagemDeErro: String?

    init(papelInicial: PapelUsuario, caminho: Binding<NavigationPath>) {
        _papel = State(initialValue: papelInicial)
        _caminho = caminho
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Tipo de cadastro")
                        .font(.subheadline)
                        .foregroundStyle(Tema.textoSecundario)
                    Picker("Tipo de cadastro", selection: $papel) {
                        Text("Solicitante").tag(PapelUsuario.contratante)
                        Text("Intérprete").tag(PapelUsuario.interprete)
                    }
                    .pickerStyle(.segmented)
                }

                VStack(spacing: 0) {
                    LinhaCampo(titulo: "Nome:", texto: $nome, placeholder: "Seu nome")
                    LinhaCampo(titulo: "E-mail:", texto: $email,
                               placeholder: "nome@email.com", teclado: .emailAddress)
                    LinhaCampo(titulo: "Senha:", texto: $senha, placeholder: "Senha", seguro: true)
                    LinhaCampo(titulo: "Senha conf.:", texto: $confirmacao,
                               placeholder: "Repita a senha", seguro: true)
                }

                Button("Continuar", action: continuar)
                    .buttonStyle(PilulaPrincipal())

                SeparadorOu(texto: "ou cadastre-se com")

                BotoesLoginSocial(aoReceber: continuarComSocial, aoFalhar: { mensagemDeErro = $0 })

                HStack(spacing: 4) {
                    Text("Já tem conta?")
                        .foregroundStyle(Tema.textoSecundario)
                    NavigationLink(value: RotaEntrada.entrar) {
                        Text("Entrar")
                            .fontWeight(.semibold)
                    }
                }
                .font(.subheadline)
            }
            .padding(.horizontal, 20)
            .padding(.top, 24)
            .padding(.bottom, 16)
        }
        .fundoPonte()
        .navigationTitle("Criar a conta")
        .navigationBarTitleDisplayMode(.large)
        .alertaDeErro($mensagemDeErro)
    }

    private func continuar() {
        do {
            try store.validarCriacaoDeConta(nome: nome, email: email, senha: senha, confirmacao: confirmacao)
            let dados = DadosBasicos(nome: nome.trimmingCharacters(in: .whitespaces),
                                     email: AppStore.normalizar(email),
                                     senhaHash: AppStore.gerarHash(senha),
                                     provedor: nil,
                                     provedorID: "")
            caminho.append(RotaEntrada.cadastro(papel, dados))
        } catch {
            mensagemDeErro = error.localizedDescription
        }
    }

    private func continuarComSocial(_ conta: ContaSocial) {
        do {
            // Se a pessoa já tinha conta ligada a esse login, entra direto.
            if try store.entrarComSocial(conta) { return }
            let dados = DadosBasicos(nome: conta.nome,
                                     email: conta.email,
                                     senhaHash: "",
                                     provedor: conta.provedor,
                                     provedorID: conta.id)
            caminho.append(RotaEntrada.cadastro(papel, dados))
        } catch {
            mensagemDeErro = error.localizedDescription
        }
    }
}

#Preview {
    NavigationStack { CriarContaView(papelInicial: .contratante, caminho: .constant(NavigationPath())) }
        .environment(PreviewDados.semLogin())
        .temaPonte()
}
