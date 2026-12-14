import SwiftUI

// Atalho para o WhatsApp (link wa.me). Não precisa de permissão nem de configuração extra:
// se o WhatsApp estiver instalado, ele abre direto na conversa; se não, abre no navegador.
enum WhatsApp {
    // Só os números. Se vier com DDD e sem o código do país (10 ou 11 dígitos), coloca o 55 do Brasil.
    static func numero(de telefone: String) -> String? {
        var digitos = telefone.filter(\.isNumber)
        if digitos.hasPrefix("0") { digitos.removeFirst() }
        guard digitos.count >= 10 else { return nil }
        return digitos.count <= 11 ? "55" + digitos : digitos
    }

    static func link(telefone: String, mensagem: String) -> URL? {
        guard let digitos = Self.numero(de: telefone),
              var componentes = URLComponents(string: "https://wa.me/\(digitos)") else { return nil }
        componentes.queryItems = [URLQueryItem(name: "text", value: mensagem)]
        return componentes.url
    }
}

// Botão "Chamar no WhatsApp" com uma mensagem já escrita.
struct BotaoWhatsApp: View {
    let telefone: String
    let mensagem: String
    var comoPilula = false
    @Environment(\.openURL) private var abrir

    var body: some View {
        if let url = WhatsApp.link(telefone: telefone, mensagem: mensagem) {
            Button {
                abrir(url)
            } label: {
                Label("Chamar no WhatsApp", systemImage: "message.fill")
            }
            .modifier(EstiloDoBotaoWhatsApp(comoPilula: comoPilula))
        } else {
            Text("O telefone cadastrado não parece válido para o WhatsApp.")
                .font(.footnote)
                .foregroundStyle(Tema.textoSecundario)
        }
    }
}

private struct EstiloDoBotaoWhatsApp: ViewModifier {
    let comoPilula: Bool

    func body(content: Content) -> some View {
        if comoPilula {
            content.buttonStyle(PilulaPrincipal())
        } else {
            content.font(.subheadline)
        }
    }
}

// Linha "Telefone" que abre o WhatsApp ao tocar.
struct LinhaWhatsApp: View {
    let titulo: String
    let telefone: String
    let mensagem: String
    @Environment(\.openURL) private var abrir

    var body: some View {
        if let url = WhatsApp.link(telefone: telefone, mensagem: mensagem) {
            VStack(spacing: 0) {
                Button {
                    abrir(url)
                } label: {
                    HStack(alignment: .top, spacing: 16) {
                        Text(titulo)
                            .frame(width: 110, alignment: .leading)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(telefone)
                                .foregroundStyle(Tema.destaque)
                            Text("Toque para chamar no WhatsApp")
                                .font(.footnote)
                                .foregroundStyle(Tema.textoSecundario)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        Image(systemName: "message.fill")
                            .foregroundStyle(Tema.destaque)
                    }
                    .padding(.vertical, 14)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                Divider()
            }
        } else {
            LinhaInfo(titulo: titulo, valor: telefone)
        }
    }
}

extension Agendamento {
    // Mensagem inicial que o contratante manda ao intérprete.
    func textoParaOInterprete(nomeDoInterprete: String, nomeDoContratante: String) -> String {
        "Olá, \(nomeDoInterprete)! Aqui é \(nomeDoContratante). Você aceitou meu agendamento do Ponte (\(inicio.textoDia), \(textoPeriodo)). Vamos combinar os detalhes?"
    }

    // Mensagem inicial que o intérprete manda ao contratante.
    func textoParaOContratante(nomeDoContratante: String, nomeDoInterprete: String) -> String {
        "Olá, \(nomeDoContratante)! Aqui é \(nomeDoInterprete). Aceitei seu agendamento do Ponte (\(inicio.textoDia), \(textoPeriodo)). Vamos combinar os detalhes?"
    }
}
