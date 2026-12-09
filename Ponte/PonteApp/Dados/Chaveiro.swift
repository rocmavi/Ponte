import Foundation
import Security

// Guarda e-mail e senha no Keychain (o cofre do iPhone) para a opção "Lembrar a senha".
enum Chaveiro {
    struct Credencial: Codable {
        let email: String
        let senha: String
    }

    private static let servico = "ponte.lembrar-senha"
    private static let conta = "ultimo-login"

    static func salvar(email: String, senha: String) {
        guard let dados = try? JSONEncoder().encode(Credencial(email: email, senha: senha)) else { return }
        apagar()
        let consulta: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: servico,
            kSecAttrAccount as String: conta,
            kSecValueData as String: dados,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]
        SecItemAdd(consulta as CFDictionary, nil)
    }

    static func ler() -> Credencial? {
        let consulta: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: servico,
            kSecAttrAccount as String: conta,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var resultado: AnyObject?
        guard SecItemCopyMatching(consulta as CFDictionary, &resultado) == errSecSuccess,
              let dados = resultado as? Data else { return nil }
        return try? JSONDecoder().decode(Credencial.self, from: dados)
    }

    static func apagar() {
        let consulta: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: servico,
            kSecAttrAccount as String: conta
        ]
        SecItemDelete(consulta as CFDictionary)
    }
}
