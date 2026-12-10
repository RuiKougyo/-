import Foundation

/// 翻訳先として選べる言語。rawValue は DeepL API の target_lang コード。
enum TargetLanguage: String, CaseIterable, Codable, Identifiable {
    case englishUS = "EN-US"
    case englishUK = "EN-GB"
    case chineseSimplified = "ZH-HANS"
    case chineseTraditional = "ZH-HANT"
    case korean = "KO"
    case french = "FR"
    case german = "DE"
    case spanish = "ES"
    case italian = "IT"
    case portugueseBR = "PT-BR"
    case portuguesePT = "PT-PT"
    case russian = "RU"
    case indonesian = "ID"
    case turkish = "TR"
    case ukrainian = "UK"
    case arabic = "AR"
    case dutch = "NL"
    case polish = "PL"
    case swedish = "SV"

    var id: String { rawValue }

    /// 設定画面などに出す日本語名
    var displayName: String {
        switch self {
        case .englishUS: return "英語（米国）"
        case .englishUK: return "英語（英国）"
        case .chineseSimplified: return "中国語（簡体字）"
        case .chineseTraditional: return "中国語（繁体字）"
        case .korean: return "韓国語"
        case .french: return "フランス語"
        case .german: return "ドイツ語"
        case .spanish: return "スペイン語"
        case .italian: return "イタリア語"
        case .portugueseBR: return "ポルトガル語（ブラジル）"
        case .portuguesePT: return "ポルトガル語（欧州）"
        case .russian: return "ロシア語"
        case .indonesian: return "インドネシア語"
        case .turkish: return "トルコ語"
        case .ukrainian: return "ウクライナ語"
        case .arabic: return "アラビア語"
        case .dutch: return "オランダ語"
        case .polish: return "ポーランド語"
        case .swedish: return "スウェーデン語"
        }
    }

    /// キーボード上のボタンに出す短いラベル
    var shortLabel: String {
        switch self {
        case .englishUS: return "🇺🇸 英"
        case .englishUK: return "🇬🇧 英"
        case .chineseSimplified: return "🇨🇳 中"
        case .chineseTraditional: return "🇹🇼 繁"
        case .korean: return "🇰🇷 韓"
        case .french: return "🇫🇷 仏"
        case .german: return "🇩🇪 独"
        case .spanish: return "🇪🇸 西"
        case .italian: return "🇮🇹 伊"
        case .portugueseBR: return "🇧🇷 葡"
        case .portuguesePT: return "🇵🇹 葡"
        case .russian: return "🇷🇺 露"
        case .indonesian: return "🇮🇩 尼"
        case .turkish: return "🇹🇷 土"
        case .ukrainian: return "🇺🇦 宇"
        case .arabic: return "🇸🇦 亜"
        case .dutch: return "🇳🇱 蘭"
        case .polish: return "🇵🇱 波"
        case .swedish: return "🇸🇪 瑞"
        }
    }

    /// 初回起動時に選ばれている言語
    static let defaults: [TargetLanguage] = [.englishUS, .chineseSimplified, .korean]
}
