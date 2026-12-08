import Foundation

/// Texto da interface no idioma do usuário.
/// A chave é o próprio texto em português; as traduções ficam em
/// Resources/<idioma>.lproj/Localizable.strings. Sem tradução, mostra a chave.
func tr(_ key: String, _ args: CVarArg...) -> String {
    let text = Bundle.main.localizedString(forKey: key, value: key, table: nil)
    return args.isEmpty ? text : String(format: text, arguments: args)
}
