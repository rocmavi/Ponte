import SwiftUI
import UIKit

// Peças visuais reaproveitadas pelas telas (parecidas com o wireframe).

// Botão azul em formato de pílula, como nos wireframes.
struct PilulaAzul: ButtonStyle {
    @Environment(\.isEnabled) private var habilitado

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.medium))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(Capsule().fill(Color.accentColor))
            .opacity(habilitado ? (configuration.isPressed ? 0.8 : 1) : 0.4)
    }
}

// Quadrado branco com sombra (espaço da logo ou da foto).
struct AvatarQuadrado: View {
    var simbolo = "person.fill"
    var tamanho: CGFloat = 160
    var cor: Color = .secondary

    var body: some View {
        RoundedRectangle(cornerRadius: tamanho * 0.22, style: .continuous)
            .fill(Color(.systemBackground))
            .frame(width: tamanho, height: tamanho)
            .shadow(color: .black.opacity(0.15), radius: 20, y: 10)
            .overlay {
                Image(systemName: simbolo)
                    .font(.system(size: tamanho * 0.35))
                    .foregroundStyle(cor)
            }
    }
}

// Cartão arredondado ("Content Area" do wireframe).
struct CartaoArea<Conteudo: View>: View {
    let conteudo: Conteudo

    init(@ViewBuilder conteudo: () -> Conteudo) {
        self.conteudo = conteudo()
    }

    var body: some View {
        conteudo
            .frame(maxWidth: .infinity, minHeight: 100, alignment: .leading)
            .padding(20)
            .background(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(Color(.systemBackground))
            )
            .shadow(color: .black.opacity(0.1), radius: 12, y: 4)
    }
}

// Linha "Título / Valor" editável.
struct LinhaCampo: View {
    let titulo: String
    @Binding var texto: String
    var placeholder = "Valor"
    var seguro = false
    var teclado: UIKeyboardType = .default

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 16) {
                Text(titulo)
                    .frame(width: 110, alignment: .leading)
                Group {
                    if seguro {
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
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, 14)
            Divider()
        }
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
