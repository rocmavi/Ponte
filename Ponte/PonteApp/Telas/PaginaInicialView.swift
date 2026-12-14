import SwiftUI

// Tela 1 (wireframe "Página inicial"): cadastro ou entrar.
struct PaginaInicialView: View {
    var body: some View {
        VStack(spacing: 14) {
            Spacer()
            Text("Ponte")
                .font(.largeTitle.bold())
                .padding(.top, 16)

            Text("Conecte quem precisa de comunicação a quem sabe oferecê-la")
                .font(.subheadline)
                .foregroundStyle(Tema.textoSecundario)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            Spacer()

            NavigationLink(value: RotaEntrada.criarConta(.contratante)) {
                Text("Cadastro")
            }
            .buttonStyle(PilulaPrincipal())

            NavigationLink(value: RotaEntrada.entrar) {
                Text("Já tenho conta. Entrar")
                    .font(.subheadline)
                    .foregroundStyle(Tema.textoSecundario)
                    .padding(.vertical, 4)
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 12)
        .fundoPonte()
    }
}

#Preview {
    NavigationStack { PaginaInicialView() }
        .environment(PreviewDados.semLogin())
        .temaPonte()
}
