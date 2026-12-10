import Foundation

/// アプリ本体とキーボード拡張で共有する設定。
/// App Group の UserDefaults に保存するので、両方のターゲットから同じ値が見える。
final class AppSettings {
    static let shared = AppSettings()

    private enum Key {
        static let apiKey = "deeplApiKey"
        static let targetLanguages = "targetLanguages"
        static let formality = "formality"
    }

    private let defaults: UserDefaults

    init(defaults: UserDefaults? = nil) {
        if let defaults {
            self.defaults = defaults
        } else {
            // Info.plist の AppGroupID は project.yml の APP_GROUP_ID から埋め込まれる
            let groupID = Bundle.main.object(forInfoDictionaryKey: "AppGroupID") as? String ?? ""
            self.defaults = UserDefaults(suiteName: groupID) ?? .standard
        }
    }

    /// DeepL の認証キー（末尾が ":fx" なら無料版）
    var apiKey: String {
        get { defaults.string(forKey: Key.apiKey) ?? "" }
        set { defaults.set(newValue.trimmingCharacters(in: .whitespacesAndNewlines), forKey: Key.apiKey) }
    }

    /// 翻訳先の言語（並び順どおりにキーボードへ表示）
    var targetLanguages: [TargetLanguage] {
        get {
            guard let codes = defaults.stringArray(forKey: Key.targetLanguages) else {
                return TargetLanguage.defaults
            }
            return codes.compactMap(TargetLanguage.init(rawValue:))
        }
        set { defaults.set(newValue.map(\.rawValue), forKey: Key.targetLanguages) }
    }

    /// 丁寧さ（対応言語のみ有効）
    var formality: Formality {
        get { Formality(rawValue: defaults.string(forKey: Key.formality) ?? "") ?? .standard }
        set { defaults.set(newValue.rawValue, forKey: Key.formality) }
    }
}

enum Formality: String, CaseIterable, Identifiable {
    case standard = "default"
    case more = "prefer_more"
    case less = "prefer_less"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .standard: return "標準"
        case .more: return "丁寧に"
        case .less: return "くだけた感じに"
        }
    }
}
