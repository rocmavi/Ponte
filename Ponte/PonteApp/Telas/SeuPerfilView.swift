import SwiftUI
import PhotosUI
import UniformTypeIdentifiers

// Tela "Perfil": foto e dados editáveis. Abre dentro do sheet "Conta"
// ("Finalizar sessão" no fim da página e botão X). Foto redonda no topo, como no iPhone.
struct SeuPerfilView: View {
    let usuario: Usuario
    var comExclusao = true
    var aoFinalizarSessao: (() -> Void)? = nil
    var fechar: (() -> Void)? = nil
    @Environment(AppStore.self) private var store

    @State private var editando = false
    @State private var nome = ""
    @State private var telefone = ""
    @State private var cidade = ""
    @State private var organizacao = ""
    @State private var tipo = "Empresa"
    @State private var linguas = ""
    @State private var formacao = ""
    @State private var redesSociais = ""
    @State private var portfolio = ""
    @State private var areasDeAtuacao = ""
    @State private var resumo = ""
    @State private var fotoEscolhida: PhotosPickerItem?
    @State private var mensagemDeErro: String?
    @State private var confirmandoRemocaoDaFoto = false
    @State private var escolhendoArquivo = false

    private let tipos = ["Empresa", "Escola ou faculdade", "Eventos", "Pessoa física"]

    private var ehInterprete: Bool { usuario.papel == .interprete }

    private var tituloDoResumo: String {
        ehInterprete ? "Sobre mim" : "Sobre a empresa ou sobre você"
    }

    private var dicaDoResumo: String {
        ehInterprete ? "Conte sua experiência (opcional)" : "Conte quem você é e o que precisa (opcional)"
    }

    var body: some View {
        conteudo
        .background(Tema.fundoAgrupado.ignoresSafeArea())
        .navigationTitle("Seu perfil")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(editando)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                if editando {
                    Button { editando = false } label: { Image(systemName: "xmark") }
                        .accessibilityLabel("Cancelar")
                }
            }
            ToolbarItemGroup(placement: .topBarTrailing) {
                if editando {
                    Button(action: salvar) { Image(systemName: "checkmark") }
                        .accessibilityLabel("Salvar")
                } else {
                    Button(action: comecarEdicao) { Image(systemName: "pencil") }
                        .accessibilityLabel("Editar")
                    if let fechar { BotaoFechar(acao: fechar) }
                }
            }
        }
        .onChange(of: fotoEscolhida) { _, item in
            carregarFoto(item)
        }
        .alertaDeErro($mensagemDeErro)
        .alert("Remover a foto do perfil?", isPresented: $confirmandoRemocaoDaFoto) {
            Button("Remover foto", role: .destructive) {
                fotoEscolhida = nil
                store.removerFotoDoUsuarioAtual()
            }
            Button("Cancelar", role: .cancel) {}
        }
    }

    private var conteudo: some View {
        ScrollView {
            VStack(spacing: 24) {
                VStack(spacing: 20) {
                    FotoRedonda(usuario: usuario, tamanho: 190)
                        .overlay(alignment: .topTrailing) {
                            // Bolinha "−" para remover a foto, como no iPhone.
                            if usuario.fotoVersao > 0 {
                                Button { confirmandoRemocaoDaFoto = true } label: {
                                    Image(systemName: "minus")
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundStyle(.white)
                                        .frame(width: 34, height: 34)
                                        .background(Circle().fill(Color(white: 0.3).opacity(0.9)))
                                }
                                .accessibilityLabel("Remover foto")
                                .offset(x: -4, y: 8)
                            }
                        }

                    PhotosPicker(selection: $fotoEscolhida, matching: .images) {
                        Text(usuario.fotoVersao > 0 ? "Trocar foto" : "Escolher foto")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(Tema.destaque)
                            .padding(.horizontal, 26)
                            .padding(.vertical, 12)
                            .background(Capsule().fill(Tema.superficie))
                    }
                }
                .padding(.top, 16)

                VStack(spacing: 0) {
                    if editando {
                        camposEditaveis
                    } else {
                        camposDeLeitura
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, -1)   // esconde o último traço separador
                .background(Tema.superficie)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .padding(.horizontal, 20)

                // "Finalizar sessão" rola junto com o conteúdo (não fica fixo em cima do teclado).
                if let aoFinalizarSessao, !editando {
                    Button("Finalizar sessão", action: aoFinalizarSessao)
                        .buttonStyle(PilulaPrincipal())
                        .padding(.horizontal, 20)
                        .padding(.top, 8)
                        .padding(.bottom, 32)
                }

                if comExclusao {
                    BotaoExcluirConta()
                        .padding(.top, 8)
                        .padding(.bottom, 32)
                }
            }
        }
        .scrollDismissesKeyboard(.interactively)
    }

    // MARK: - Campos

    @ViewBuilder
    private var camposDeLeitura: some View {
        LinhaInfo(titulo: "Nome", valor: usuario.nome)
        LinhaInfo(titulo: "E-mail", valor: usuario.email)
        LinhaInfo(titulo: tituloDoResumo, valor: usuario.resumo)
        if ehInterprete {
            LinhaInfo(titulo: "Línguas", valor: usuario.linguas)
            LinhaInfo(titulo: "Formação", valor: usuario.formacao)
            VStack(spacing: 0) {
                HStack(alignment: .top, spacing: 16) {
                    Text("Área de atuação")
                        .frame(width: 110, alignment: .leading)
                    if usuario.areasEmEtiquetas.isEmpty {
                        Text("—").foregroundStyle(Tema.textoSecundario)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    } else {
                        FluxoDeEtiquetas {
                            ForEach(usuario.areasEmEtiquetas, id: \.self) { Etiqueta(texto: $0) }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(.vertical, 14)
                Divider()
            }
        } else {
            LinhaInfo(titulo: "Tipo", valor: usuario.tipoContratante)
            LinhaInfo(titulo: "Organização", valor: usuario.organizacao)
        }
        LinhaInfo(titulo: "Redes sociais", valor: usuario.redesSociais)
        LinhaLink(titulo: "Portfólio", valor: usuario.portfolio ?? "")
        LinhaAnexo(usuario: usuario)
        LinhaInfo(titulo: "Telefone", valor: usuario.telefone)
        LinhaInfo(titulo: "Cidade", valor: usuario.cidade)
    }

    @ViewBuilder
    private var camposEditaveis: some View {
        LinhaCampo(titulo: "Nome", texto: $nome, placeholder: "Seu nome")
        LinhaInfo(titulo: "E-mail", valor: usuario.email)   // o e-mail não muda aqui
        CampoTextoLongo(titulo: tituloDoResumo, texto: $resumo, placeholder: dicaDoResumo)
        if ehInterprete {
            LinhaCampo(titulo: "Línguas", texto: $linguas, placeholder: "Libras, Inglês")
            LinhaCampo(titulo: "Formação", texto: $formacao, placeholder: "Formação ou certificação")
            CampoDeAreas(texto: $areasDeAtuacao)
        } else {
            LinhaEscolha(titulo: "Tipo", opcoes: tipos, selecao: $tipo)
            LinhaCampo(titulo: "Organização", texto: $organizacao, placeholder: "Nome da empresa ou escola")
        }
        LinhaCampo(titulo: "Redes sociais", texto: $redesSociais, placeholder: "@usuario, link do LinkedIn")
        LinhaCampo(titulo: "Portfólio", texto: $portfolio, placeholder: "Link do site, Drive ou Behance", teclado: .URL)
        linhaDoAnexoEditavel
        LinhaCampo(titulo: "Telefone", texto: $telefone, placeholder: "(00) 90000-0000", teclado: .phonePad)
        LinhaCampo(titulo: "Cidade", texto: $cidade, placeholder: "Sua cidade")
    }

    // Anexar (ou trocar/remover) um arquivo do portfólio. Vale na hora, como a foto.
    private var linhaDoAnexoEditavel: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 16) {
                Text("Anexo")
                    .frame(width: 110, alignment: .leading)
                VStack(alignment: .leading, spacing: 10) {
                    if usuario.temAnexo {
                        Label(usuario.anexoNome ?? "Arquivo anexado", systemImage: "paperclip")
                            .foregroundStyle(Tema.textoSecundario)
                    }
                    HStack(spacing: 16) {
                        Button(usuario.temAnexo ? "Trocar arquivo" : "Anexar arquivo") {
                            escolhendoArquivo = true
                        }
                        .foregroundStyle(Tema.destaque)
                        if usuario.temAnexo {
                            Button("Remover", role: .destructive) { store.removerAnexoDoUsuarioAtual() }
                        }
                    }
                    Text("PDF, imagem ou outro arquivo de até 10 MB.")
                        .font(.footnote)
                        .foregroundStyle(Tema.textoSecundario)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, 14)
            Divider()
        }
        .fileImporter(isPresented: $escolhendoArquivo, allowedContentTypes: [.pdf, .image, .presentation, .plainText, .rtf]) { resultado in
            switch resultado {
            case .success(let url):
                if let erro = store.anexarArquivoDoUsuarioAtual(url) { mensagemDeErro = erro }
            case .failure:
                mensagemDeErro = "Não foi possível abrir o arquivo."
            }
        }
    }

    // MARK: - Ações

    private func comecarEdicao() {
        nome = usuario.nome
        telefone = usuario.telefone
        cidade = usuario.cidade
        organizacao = usuario.organizacao
        tipo = usuario.tipoContratante.isEmpty ? "Empresa" : usuario.tipoContratante
        linguas = usuario.linguas
        formacao = usuario.formacao
        redesSociais = usuario.redesSociais
        portfolio = usuario.portfolio ?? ""
        areasDeAtuacao = usuario.areasDeAtuacao
        resumo = usuario.resumo
        editando = true
    }

    private func salvar() {
        let nomeLimpo = nome.trimmingCharacters(in: .whitespaces)
        guard !nomeLimpo.isEmpty else {
            mensagemDeErro = ErroApp.nomeVazio.localizedDescription
            return
        }
        store.atualizarUsuarioAtual { u in
            u.nome = nomeLimpo
            u.telefone = telefone
            u.cidade = cidade
            u.resumo = resumo
            u.redesSociais = redesSociais
            u.portfolio = portfolio.trimmingCharacters(in: .whitespaces).isEmpty ? nil : portfolio.trimmingCharacters(in: .whitespaces)
            if u.papel == .contratante {
                u.tipoContratante = tipo
                u.organizacao = organizacao
            } else {
                u.linguas = linguas
                u.formacao = formacao
                u.areasDeAtuacao = areasDeAtuacao
            }
        }
        editando = false
    }

    private func carregarFoto(_ item: PhotosPickerItem?) {
        guard let item else { return }
        Task {
            if let dados = try? await item.loadTransferable(type: Data.self) {
                store.salvarFotoDoUsuarioAtual(dados)
            } else {
                mensagemDeErro = "Não foi possível carregar a foto."
            }
            fotoEscolhida = nil
        }
    }
}

// Foto redonda do perfil (ou o símbolo de pessoa, se ainda não tem foto).
private struct FotoRedonda: View {
    let usuario: Usuario
    var tamanho: CGFloat = 190
    @Environment(AppStore.self) private var store

    var body: some View {
        Circle()
            .fill(Tema.superficie)
            .frame(width: tamanho, height: tamanho)
            .overlay {
                if let imagem = store.foto(de: usuario) {
                    Image(uiImage: imagem)
                        .resizable()
                        .scaledToFill()
                        .frame(width: tamanho, height: tamanho)
                        .clipShape(Circle())
                } else {
                    Image(systemName: "person.fill")
                        .font(.system(size: tamanho * 0.38))
                        .foregroundStyle(Tema.textoSecundario)
                }
            }
    }
}

#Preview("Contratante") {
    NavigationStack { SeuPerfilView(usuario: PreviewDados.contratante, comExclusao: false, aoFinalizarSessao: {}, fechar: {}) }
        .environment(PreviewDados.comContratante())
        .temaPonte()
}

#Preview("Intérprete") {
    NavigationStack { SeuPerfilView(usuario: PreviewDados.interprete, comExclusao: false, aoFinalizarSessao: {}, fechar: {}) }
        .environment(PreviewDados.comInterprete())
        .temaPonte()
}
