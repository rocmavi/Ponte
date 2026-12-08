import SwiftUI

// Tela 1 (wireframe "Página inicial"): escolher entre intérprete e contratante.
struct PaginaInicialView: View {
    var body: some View {
        VStack(spacing: 14) {
            Spacer()

            AvatarQuadrado(simbolo: "link", tamanho: 240)

            Text("Ponte")
                .font(.largeTitle.bold())
                .padding(.top, 16)

            Text("Conecte quem precisa de comunicação a quem sabe oferecê-la")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            Spacer()

            NavigationLink(value: RotaEntrada.criarConta(.interprete)) {
                Text("Sou intérprete")
            }
            .buttonStyle(PilulaPrincipal())

            NavigationLink(value: RotaEntrada.criarConta(.contratante)) {
                Text("Sou contratante")
            }
            .buttonStyle(PilulaPrincipal())

            NavigationLink(value: RotaEntrada.entrar) {
                Text("Já tenho conta. Entrar")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 4)
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 12)
    }
}

#Preview {
    NavigationStack { PaginaInicialView() }
        .environment(PreviewDados.semLogin())
        .temaPonte()
}
