import SwiftUI
import PhotosUI

// Tela "Seu perfil": foto, dados editáveis e (para o intérprete) aparecer na lista.
// O botão Sair fica no menu da foto, na tela principal.
struct SeuPerfilView: View {
    let usuario: Usuario
    @Environment(AppStore.self) private var store

    @State private var editando = false
    @State private var nome = ""
    @State private var telefone = ""
    @State private var cidade = ""
    @State private var organizacao = ""
    @State private var tipo = ""
    @State private var linguas = ""
    @State private var formacao = ""
    @State private var redesSociais = ""
    @State private var areas = ""
    @State private var resumo = ""
    @State private var fotoEscolhida: PhotosPickerItem?
    @State private var mensagemDeErro: String?
    
    private var tituloDoResumo: String {
        usuario.papel == .contratante ? "Sobre a empresa ou sobre você:" : "Sobre mim:"
    }

    private var dicaDoResumo: String {
        usuario.papel == .contratante
            ? "Explique que tipo de empresa é e o que ela faz, ou fale um pouco sobre você"
            : "Fale um pouco sobre você, sua experiência e como gosta de trabalhar"
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                VStack(spacing: 10) {
                    FotoDoUsuario(usuario: usuario, tamanho: 200)

                    PhotosPicker(selection: $fotoEscolhida, matching: .images) {
                        Label(usuario.fotoVersao > 0 ? "Trocar foto" : "Adicionar foto",
                              systemImage: "camera")
                            .font(.subheadline)
                    }
                }
                .padding(.top, 16)

                VStack(spacing: 0) {
                    if editando {
                        camposEditaveis
                    } else {
                        camposDeLeitura
                    }

                    if usuario.papel == .interprete {
                        Toggle("Aparece na lista", isOn: Binding(
                            get: { usuario.disponivel },
                            set: { novoValor in
                                store.atualizarUsuarioAtual { $0.disponivel = novoValor }
                            }
                        ))
                        .padding(.vertical, 8)
                        Divider()
                    }
                }
                .padding(.horizontal, 20)
            }
        }
        .navigationTitle("Seu perfil")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                if editando {
                    Button("Cancelar") { editando = false }
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                if editando {
                    Button("Salvar", action: salvar)
                } else {
                    Button("Editar", action: comecarEdicao)
                }
            }
        }
        .onChange(of: fotoEscolhida) { _, item in
            carregarFoto(item)
        }
        .alertaDeErro($mensagemDeErro)
    }

    // MARK: - Campos

    @ViewBuilder
    private var camposDeLeitura: some View {
        LinhaInfo(titulo: "Nome:", valor: usuario.nome)
        LinhaInfo(titulo: "E-mail:", valor: usuario.email)
        if usuario.papel == .contratante {
            LinhaInfo(titulo: "Tipo:", valor: usuario.tipoContratante)
            LinhaInfo(titulo: "Organização:", valor: usuario.organizacao)
        } else {
            LinhaInfo(titulo: "Línguas:", valor: usuario.linguas)
            LinhaInfo(titulo: "Formação:", valor: usuario.formacao)
            LinhaInfo(titulo: "Área de atuação:", valor: usuario.areasDeAtuacao)
            LinhaInfo(titulo: "Redes sociais:", valor: usuario.redesSociais)
            LinhaInfo(titulo: "Horários:", valor: usuario.resumoDosHorarios)
        }
        LinhaInfo(titulo: "Telefone:", valor: usuario.telefone)
        LinhaInfo(titulo: "Cidade:", valor: usuario.cidade)
        LinhaInfo(titulo: tituloDoResumo, valor: usuario.resumo)
    }

    @ViewBuilder
    private var camposEditaveis: some View {
        LinhaCampo(titulo: "Nome:", texto: $nome, placeholder: "Seu nome")
        LinhaInfo(titulo: "E-mail:", valor: usuario.email)   // o e-mail não muda aqui
        if usuario.papel == .contratante {
            LinhaCampo(titulo: "Tipo:", texto: $tipo, placeholder: "Que tipo de empresa ou escola")
            LinhaCampo(titulo: "Organização:", texto: $organizacao, placeholder: "Nome da empresa ou escola")
        } else {
            LinhaCampo(titulo: "Línguas:", texto: $linguas, placeholder: "Libras, Inglês")
            LinhaCampo(titulo: "Formação:", texto: $formacao, placeholder: "Formação ou certificação")
            LinhaCampo(titulo: "Área de atuação:", texto: $areas, placeholder: "Artes, Política, Saúde...")
            LinhaCampo(titulo: "Redes sociais:", texto: $redesSociais, placeholder: "Instagram, LinkedIn...")
        }
        LinhaCampo(titulo: "Telefone:", texto: $telefone, placeholder: "(00) 90000-0000", teclado: .phonePad)
        LinhaCampo(titulo: "Cidade:", texto: $cidade, placeholder: "Sua cidade")
        CampoTextoLongo(titulo: tituloDoResumo + " (opcional)", texto: $resumo, placeholder: dicaDoResumo)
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
        editando = true
        redesSociais = usuario.redesSociais
        areas = usuario.areasDeAtuacao
        resumo = usuario.resumo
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
            if u.papel == .contratante {
                u.tipoContratante = tipo
                u.organizacao = organizacao
            } else {
                u.linguas = linguas
                u.formacao = formacao
                u.redesSociais = redesSociais
                u.areasDeAtuacao = areas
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

#Preview("Contratante") {
    NavigationStack { SeuPerfilView(usuario: PreviewDados.contratante) }
        .environment(PreviewDados.comContratante())
        .temaPonte()
}

#Preview("Intérprete") {
    NavigationStack { SeuPerfilView(usuario: PreviewDados.interprete) }
        .environment(PreviewDados.comInterprete())
        .temaPonte()
}
