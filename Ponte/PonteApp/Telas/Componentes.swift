import SwiftUI
import QuickLook
import UIKit

// Peças visuais reaproveitadas pelas telas (parecidas com o wireframe).

// Botão em formato de pílula, na cor principal do app.
struct PilulaPrincipal: ButtonStyle {
    @Environment(\.isEnabled) private var habilitado

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.medium))
            .foregroundStyle(Tema.textoNoBotao)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(Capsule().fill(Tema.principal))
            .opacity(habilitado ? (configuration.isPressed ? 0.8 : 1) : 0.4)
    }
}

// Quadrado com sombra (espaço da logo ou da foto).
// No modo escuro a sombra não aparece, então usamos fundo mais claro e um contorno fino.
// Se houver uma imagem, ela preenche o quadrado; senão aparece o símbolo.
struct AvatarQuadrado: View {
    var simbolo = "person.fill"
    var tamanho: CGFloat = 160
    var cor: Color = .secondary
    var imagem: UIImage? = nil
    @Environment(\.colorScheme) private var esquema

    var body: some View {
        let forma = RoundedRectangle(cornerRadius: tamanho * 0.22, style: .continuous)

        forma
            .fill(Tema.superficie)
            .frame(width: tamanho, height: tamanho)
            .overlay {
                if let imagem {
                    Image(uiImage: imagem)
                        .resizable()
                        .scaledToFill()
                        .frame(width: tamanho, height: tamanho)
                        .clipShape(forma)
                } else {
                    Image(systemName: simbolo)
                        .font(.system(size: tamanho * 0.35))
                        .foregroundStyle(cor)
                }
            }
            .overlay {
                forma.strokeBorder(Tema.borda, lineWidth: 1)
            }
            .shadow(color: esquema == .dark ? Color.clear : Color.black.opacity(0.15), radius: 20, y: 10)
    }
}

// Foto de uma pessoa (ou o símbolo, se ela ainda não escolheu foto).
struct FotoDoUsuario: View {
    let usuario: Usuario
    var tamanho: CGFloat = 160
    var simbolo = "person.fill"
    @Environment(AppStore.self) private var store

    var body: some View {
        AvatarQuadrado(simbolo: simbolo, tamanho: tamanho, imagem: store.foto(de: usuario))
    }
}

// Cartão arredondado ("Content Area" do wireframe).
struct CartaoArea<Conteudo: View>: View {
    let conteudo: Conteudo
    @Environment(\.colorScheme) private var esquema

    init(@ViewBuilder conteudo: () -> Conteudo) {
        self.conteudo = conteudo()
    }

    var body: some View {
        conteudo
            .frame(maxWidth: .infinity, minHeight: 100, alignment: .leading)
            .padding(20)
            .background(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(Tema.superficie)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .strokeBorder(Tema.borda, lineWidth: 1)
            }
            .shadow(color: esquema == .dark ? Color.clear : Color.black.opacity(0.1), radius: 12, y: 4)
    }
}

// Linha "Título / Valor" editável.
struct LinhaCampo: View {
    let titulo: String
    @Binding var texto: String
    var placeholder = "Valor"
    var seguro = false
    var teclado: UIKeyboardType = .default
    @State private var mostrarSenha = false

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 16) {
                Text(titulo)
                    .frame(width: 110, alignment: .leading)
                Group {
                    if seguro && !mostrarSenha {
                        SecureField(placeholder, text: $texto)
                    } else {
                        TextField(placeholder, text: $texto)
                    }
                }
                .keyboardType(teclado)
                .textInputAutocapitalization(
                    (seguro || teclado != .default) ? TextInputAutocapitalization.never
                                                    : TextInputAutocapitalization.sentences
                )
                .autocorrectionDisabled(seguro)

                if seguro {
                    Button {
                        mostrarSenha.toggle()
                    } label: {
                        Image(systemName: mostrarSenha ? "eye.slash" : "eye")
                            .foregroundStyle(Tema.textoSecundario)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(mostrarSenha ? "Esconder a senha" : "Mostrar a senha")
                }
            }
            .padding(.vertical, 14)
            Divider()
        }
    }
}

// Linha "Título / Valor" só para leitura.
struct LinhaInfo: View {
    let titulo: String
    let valor: String

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 16) {
                Text(titulo)
                    .frame(width: 110, alignment: .leading)
                Text(valor.isEmpty ? "—" : valor)
                    .foregroundStyle(Tema.textoSecundario)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, 14)
            Divider()
        }
    }
}

// Linha "Título / Escolha" (menu com opções).
struct LinhaEscolha: View {
    let titulo: String
    let opcoes: [String]
    @Binding var selecao: String

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 16) {
                Text(titulo)
                    .frame(width: 110, alignment: .leading)
                Picker(titulo, selection: $selecao) {
                    ForEach(opcoes, id: \.self) { Text($0).tag($0) }
                }
                .pickerStyle(.menu)
                .labelsHidden()
                Spacer()
            }
            .padding(.vertical, 8)
            Divider()
        }
    }
}

// "ou continue com" entre duas linhas finas.
struct SeparadorOu: View {
    var texto = "ou continue com"

    var body: some View {
        HStack(spacing: 12) {
            Rectangle().fill(Color.secondary.opacity(0.3)).frame(height: 1)
            Text(texto)
                .font(.footnote)
                .foregroundStyle(Tema.textoSecundario)
                .fixedSize()
            Rectangle().fill(Color.secondary.opacity(0.3)).frame(height: 1)
        }
    }
}

// Caixa de texto de várias linhas, com título (resumo, objetivo...).
struct CampoTextoLongo: View {
    let titulo: String
    @Binding var texto: String
    var placeholder = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(titulo)
            TextField(placeholder, text: $texto, axis: .vertical)
                .lineLimit(3...8)
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Tema.superficie)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(Color.secondary.opacity(0.3), lineWidth: 1)
                )
        }
        .padding(.vertical, 10)
    }
}

// Etiqueta colorida com a situação do pedido.
struct EtiquetaDeStatus: View {
    let status: StatusAgendamento

    private var cor: Color {
        switch status {
        case .pendente: return .orange
        case .aceito: return Tema.sucesso
        case .recusado: return .red
        case .cancelado: return .red
        }
    }

    var body: some View {
        Text(status.texto)
            .font(.caption.weight(.medium))
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Capsule().fill(cor.opacity(0.15)))
            .foregroundStyle(cor)
    }
}

// Mostra uma mensagem de erro em um alerta.
extension View {
    func alertaDeErro(_ mensagem: Binding<String?>) -> some View {
        alert("Não foi possível continuar",
              isPresented: Binding(get: { mensagem.wrappedValue != nil },
                                   set: { if !$0 { mensagem.wrappedValue = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(mensagem.wrappedValue ?? "")
        }
    }
}

// Datas em português.
private let localeBR = Locale(identifier: "pt_BR")

extension Date {
    var textoDia: String {
        formatted(Date.FormatStyle().weekday(.abbreviated).day().month(.wide).locale(localeBR))
    }

    var textoHora: String {
        formatted(Date.FormatStyle(date: .omitted, time: .shortened).locale(localeBR))
    }
}

extension Agendamento {
    // Ex.: "14:00 às 16:00 (2 h)"
    var textoPeriodo: String {
        let minutos = Int(fim.timeIntervalSince(inicio) / 60)
        let duracao = minutos >= 60
            ? (minutos % 60 == 0 ? "\(minutos / 60) h" : "\(minutos / 60) h \(minutos % 60) min")
            : "\(minutos) min"
        return "\(inicio.textoHora) às \(fim.textoHora) (\(duracao))"
    }
}


// Linha "Título / link" que abre no navegador ao tocar. Se não houver link, mostra "—".
struct LinhaLink: View {
    let titulo: String
    let valor: String
    @Environment(\.openURL) private var abrir

    private var url: URL? {
        let texto = valor.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !texto.isEmpty, !texto.contains(" ") else { return nil }
        return URL(string: texto.contains("://") ? texto : "https://" + texto)
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 16) {
                Text(titulo)
                    .frame(width: 110, alignment: .leading)
                if let url {
                    Button { abrir(url) } label: {
                        Text(valor.trimmingCharacters(in: .whitespacesAndNewlines))
                            .underline()
                            .multilineTextAlignment(.leading)
                    }
                    .foregroundStyle(Tema.destaque)
                    .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    Text(valor.isEmpty ? "—" : valor)
                        .foregroundStyle(Tema.textoSecundario)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(.vertical, 14)
            Divider()
        }
    }
}


// Linha "Anexo" do portfólio: mostra o nome do arquivo e abre a pré-visualização ao tocar.
struct LinhaAnexo: View {
    let usuario: Usuario
    @Environment(AppStore.self) private var store
    @State private var arquivo: URL?
    @State private var aviso: String?

    var body: some View {
        if usuario.temAnexo {
            VStack(spacing: 0) {
                HStack(alignment: .top, spacing: 16) {
                    Text("Anexo")
                        .frame(width: 110, alignment: .leading)
                    VStack(alignment: .leading, spacing: 4) {
                        Button {
                            if let url = store.urlDoAnexo(de: usuario) {
                                arquivo = url
                            } else {
                                aviso = "O arquivo ainda está sendo baixado. Tente de novo em instantes."
                            }
                        } label: {
                            Label(usuario.anexoNome ?? "Abrir arquivo", systemImage: "paperclip")
                                .multilineTextAlignment(.leading)
                        }
                        .foregroundStyle(Tema.destaque)

                        if let aviso {
                            Text(aviso)
                                .font(.footnote)
                                .foregroundStyle(Tema.textoSecundario)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.vertical, 14)
                Divider()
            }
            .quickLookPreview($arquivo)
        }
    }
}
