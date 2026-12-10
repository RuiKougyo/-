import Foundation

enum TranslationError: LocalizedError {
    case missingAPIKey
    case emptyText
    case http(status: Int, message: String)
    case invalidResponse

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "APIキーが未設定です。アプリ本体を開いて設定してください。"
        case .emptyText:
            return "翻訳する日本語がありません。"
        case let .http(status, message):
            switch status {
            case 403: return "APIキーが正しくありません（403）。"
            case 429: return "リクエストが多すぎます。少し待ってください（429）。"
            case 456: return "今月の翻訳文字数の上限に達しました（456）。"
            default: return "翻訳に失敗しました（\(status)）: \(message)"
            }
        case .invalidResponse:
            return "翻訳サービスから予期しない応答がありました。"
        }
    }
}

/// DeepL API で日本語を翻訳する。
struct DeepLTranslator {
    let apiKey: String
    var formality: Formality = .standard
    var session: URLSession = .shared

    /// 無料版キー（末尾 ":fx"）と有料版でエンドポイントが違う
    var endpoint: URL {
        apiKey.hasSuffix(":fx")
            ? URL(string: "https://api-free.deepl.com/v2/translate")!
            : URL(string: "https://api.deepl.com/v2/translate")!
    }

    /// formality を指定できる言語（それ以外に送るとエラーになる）
    static let formalitySupported: Set<TargetLanguage> = [
        .german, .french, .italian, .spanish, .dutch, .polish,
        .portugueseBR, .portuguesePT, .russian,
    ]

    func makeRequest(text: String, to target: TargetLanguage) throws -> URLRequest {
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.timeoutInterval = 15
        request.setValue("DeepL-Auth-Key \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        var body: [String: Any] = [
            "text": [text],
            "source_lang": "JA",
            "target_lang": target.rawValue,
        ]
        if formality != .standard, Self.formalitySupported.contains(target) {
            body["formality"] = formality.rawValue
        }
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        return request
    }

    static func parse(_ data: Data) throws -> String {
        struct Response: Decodable {
            struct Item: Decodable { let text: String }
            let translations: [Item]
        }
        guard let first = try? JSONDecoder().decode(Response.self, from: data).translations.first else {
            throw TranslationError.invalidResponse
        }
        return first.text
    }

    func translate(_ text: String, to target: TargetLanguage) async throws -> String {
        guard !apiKey.isEmpty else { throw TranslationError.missingAPIKey }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw TranslationError.emptyText }

        let (data, response) = try await session.data(for: makeRequest(text: trimmed, to: target))
        guard let http = response as? HTTPURLResponse else { throw TranslationError.invalidResponse }
        guard (200..<300).contains(http.statusCode) else {
            let message = String(data: data, encoding: .utf8) ?? ""
            throw TranslationError.http(status: http.statusCode, message: String(message.prefix(200)))
        }
        return try Self.parse(data)
    }

    /// 複数言語へ同時に翻訳する。結果は targets と同じ順番で返す。
    func translate(_ text: String, to targets: [TargetLanguage]) async -> [(TargetLanguage, Result<String, Error>)] {
        await withTaskGroup(of: (Int, Result<String, Error>).self) { group in
            for (index, target) in targets.enumerated() {
                group.addTask {
                    do { return (index, .success(try await translate(text, to: target))) }
                    catch { return (index, .failure(error)) }
                }
            }
            var results = [Result<String, Error>?](repeating: nil, count: targets.count)
            for await (index, result) in group { results[index] = result }
            return zip(targets, results).map { ($0, $1!) }
        }
    }
}
