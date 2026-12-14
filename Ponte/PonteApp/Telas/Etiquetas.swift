import SwiftUI

// Etiqueta (tag) arredondada, usada para áreas de atuação e disponibilidade.
struct Etiqueta: View {
    let texto: String
    var cor: Color? = nil   // sem cor: usa o marrom padrão das áreas

    var body: some View {
        Text(texto)
            .font(.caption.weight(.medium))
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(Capsule().fill(cor.map { $0.opacity(0.18) } ?? Tema.etiquetaFundo))
            .foregroundStyle(cor ?? Tema.etiquetaTexto)
    }
}

// Coloca as etiquetas lado a lado e passa para a linha de baixo quando não cabem.
struct FluxoDeEtiquetas: Layout {
    var espaco: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let largura = proposal.width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var alturaDaLinha: CGFloat = 0
        var maior: CGFloat = 0
        for subview in subviews {
            let tamanho = subview.sizeThatFits(.unspecified)
            if x > 0 && x + tamanho.width > largura {
                y += alturaDaLinha + espaco
                x = 0
                alturaDaLinha = 0
            }
            x += tamanho.width + espaco
            alturaDaLinha = max(alturaDaLinha, tamanho.height)
            maior = max(maior, x - espaco)
        }
        // Ocupa a largura oferecida. Se devolvesse só a largura da linha mais comprida, a hora de
        // posicionar quebraria linhas diferentes das contadas aqui e as etiquetas se sobreporiam.
        return CGSize(width: largura.isFinite ? largura : maior, height: y + alturaDaLinha)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var alturaDaLinha: CGFloat = 0
        for subview in subviews {
            let tamanho = subview.sizeThatFits(.unspecified)
            if x > bounds.minX && x + tamanho.width > bounds.maxX {
                y += alturaDaLinha + espaco
                x = bounds.minX
                alturaDaLinha = 0
            }
            subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(tamanho))
            x += tamanho.width + espaco
            alturaDaLinha = max(alturaDaLinha, tamanho.height)
        }
    }
}

// Áreas de atuação em etiquetas e, logo abaixo, a etiqueta de disponibilidade.
// A disponibilidade vem dos horários do intérprete (veja AppStore.estaDisponivel).
struct AreasEDisponibilidade: View {
    let interprete: Usuario
    var agora = Date()
    var comDisponibilidade = true   // false: só as áreas (o perfil mostra a disponibilidade em outra linha)
    @Environment(AppStore.self) private var store

    var body: some View {
        let areas = interprete.areasEmEtiquetas
        let livre = store.estaDisponivel(interprete, em: agora)

        VStack(alignment: .leading, spacing: 8) {
            if !areas.isEmpty {
                FluxoDeEtiquetas {
                    ForEach(areas, id: \.self) { area in
                        Etiqueta(texto: area)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            if comDisponibilidade {
                Etiqueta(texto: livre ? "Disponível agora" : "Indisponível agora",
                         cor: livre ? Tema.sucesso : Color.secondary)
            }
        }
    }
}

#Preview {
    AreasEDisponibilidade(interprete: PreviewDados.interprete)
        .padding()
        .environment(PreviewDados.comContratante())
        .temaPonte()
}

// Escolha das áreas de atuação por etiquetas (toque para ligar ou desligar).
// Guarda no mesmo texto de antes ("Saúde, Eventos"), então o resto do app não muda.
struct CampoDeAreas: View {
    @Binding var texto: String
    @State private var outra = ""
    @State private var adicionando = false
    @FocusState private var campoEmFoco: Bool
    @Environment(AppStore.self) private var store

    static let sugestoes = ["Saúde", "Educação", "Eventos", "Jurídico", "Empresas", "Religioso",
                            "Mídia e TV", "Cultura e arte", "Governo", "Turismo", "Esporte"]

    private func igual(_ a: String, _ b: String) -> Bool {
        a.localizedCaseInsensitiveCompare(b) == .orderedSame
    }

    private var escolhidas: [String] {
        var lista: [String] = []
        for parte in texto.components(separatedBy: CharacterSet(charactersIn: ",;/\n")) {
            let limpa = parte.trimmingCharacters(in: .whitespaces)
            if !limpa.isEmpty, !lista.contains(where: { igual($0, limpa) }) { lista.append(limpa) }
        }
        return lista
    }

    // As sugestões, mais as áreas que outros intérpretes já criaram (as mesmas do filtro da lista)
    // e as que a pessoa acabou de digitar.
    private var todas: [String] {
        var lista = Self.sugestoes
        let jaCriadas = store.interpretesDisponiveis.flatMap(\.areasEmEtiquetas)
        for area in jaCriadas + escolhidas where !lista.contains(where: { igual($0, area) }) {
            lista.append(area)
        }
        return lista
    }

    private func alternar(_ area: String) {
        var lista = escolhidas
        if let i = lista.firstIndex(where: { igual($0, area) }) {
            lista.remove(at: i)
        } else {
            lista.append(area)
        }
        texto = lista.joined(separator: ", ")
    }

    private func adicionarOutra() {
        let nova = outra.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !nova.isEmpty else { return }
        if !escolhidas.contains(where: { igual($0, nova) }) {
            texto = (escolhidas + [nova]).joined(separator: ", ")
        }
        outra = ""
        adicionando = false
    }

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 12) {
                Text("Área de atuação")
                FluxoDeEtiquetas(espaco: 8) {
                    ForEach(todas, id: \.self) { area in
                        let ligada = escolhidas.contains { igual($0, area) }
                        Button { alternar(area) } label: {
                            Text(area)
                                .font(.subheadline.weight(.medium))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Capsule().fill(ligada ? Tema.destaqueCheio : Color.clear))
                                .overlay(Capsule().stroke(Tema.destaque.opacity(0.5), lineWidth: 1))
                                .foregroundStyle(ligada ? Tema.textoNoBotao : Tema.destaque)
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(ligada ? .isSelected : [])
                    }
                    // Não achou a sua área? Toque aqui, escreva e ela vira uma etiqueta ligada.
                    Button {
                        adicionando.toggle()
                        if adicionando { campoEmFoco = true }
                    } label: {
                        Label("Outra área", systemImage: "plus")
                            .font(.subheadline.weight(.medium))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .overlay(Capsule().strokeBorder(Tema.destaque.opacity(0.5),
                                                            style: StrokeStyle(lineWidth: 1, dash: [4])))
                            .foregroundStyle(Tema.destaque)
                    }
                    .buttonStyle(.plain)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                if adicionando {
                    HStack {
                        TextField("Nome da nova área", text: $outra)
                            .focused($campoEmFoco)
                            .submitLabel(.done)
                            .onSubmit(adicionarOutra)
                        Button("Adicionar", action: adicionarOutra)
                            .disabled(outra.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                }
            }
            .padding(.vertical, 14)
            Divider()
        }
    }
}

#Preview("Áreas") {
    @Previewable @State var areas = "Educação, Eventos"
    CampoDeAreas(texto: $areas)
        .padding()
        .environment(PreviewDados.comInterprete())
        .temaPonte()
}

