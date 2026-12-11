import Foundation
import UIKit

/// キーボードの状態。UIInputViewController から入力欄の情報を受け取り、翻訳結果を持つ。
@MainActor
final class KeyboardModel: ObservableObject {
    enum RowState {
        case loading
        case done(String)
        case failed(String)
    }

    struct ResultRow: Identifiable {
        let language: TargetLanguage
        var state: RowState
        var id: String { language.rawValue }
    }

    @Published private(set) var source: (text: String, origin: SourceText.Origin)?
    @Published private(set) var rows: [ResultRow] = []
    @Published private(set) var languages: [TargetLanguage] = []
    @Published var hasFullAccess = true
    @Published var message: String?

    /// コントローラが実装する入力欄への操作
    var proxy: (() -> UITextDocumentProxy)?

    private var translateTask: Task<Void, Never>?
    /// 今表示している翻訳結果の元になった文（置き換えのときに使う）
    private var translatedSource: (text: String, origin: SourceText.Origin)?

    @Published var showingSettings = false
    @Published private(set) var hasAPIKey = false
    @Published private(set) var formality: Formality = .standard

    func reloadSettings() {
        let settings = AppSettings.shared
        languages = settings.targetLanguages
        hasAPIKey = !settings.apiKey.isEmpty
        formality = settings.formality
        // キーが無ければ最初に設定画面を出す
        if !hasAPIKey { showingSettings = true }
    }

    // MARK: キーボード内の設定（App Group が使えない環境でも設定できるように）

    /// DeepL のサイトでコピーした APIキーをクリップボードから読み込む
    func pasteAPIKey() {
        guard let text = UIPasteboard.general.string?.trimmingCharacters(in: .whitespacesAndNewlines),
              !text.isEmpty, !text.contains(" "), !text.contains("\n"), text.count <= 100 else {
            message = "APIキーをコピーしてから押してください"
            return
        }
        AppSettings.shared.apiKey = text
        reloadSettings()
        message = "APIキーを保存しました（…\(text.suffix(6))）"
    }

    func toggleLanguage(_ language: TargetLanguage) {
        var list = AppSettings.shared.targetLanguages
        if let index = list.firstIndex(of: language) {
            list.remove(at: index)
        } else {
            list.append(language)
        }
        AppSettings.shared.targetLanguages = list
        reloadSettings()
    }

    func setFormality(_ value: Formality) {
        AppSettings.shared.formality = value
        reloadSettings()
    }

    /// 入力欄の状態が変わったら呼ぶ。翻訳元の文を読み直す。
    func refreshSource() {
        guard let proxy = proxy?() else { return }
        // 翻訳結果は消さない（「挿入」で続けて複数言語を入れられるように）
        source = SourceText.extract(selected: proxy.selectedText,
                                    beforeInput: proxy.documentContextBeforeInput)
    }

    func useClipboard() {
        guard let text = UIPasteboard.general.string,
              !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            message = "クリップボードに文字がありません"
            return
        }
        // 入力欄が変わると source は読み直されるので、すぐ全言語に翻訳する
        source = (text, .clipboard)
        translate(to: languages)
    }

    func translate(to targets: [TargetLanguage]) {
        guard hasFullAccess else {
            message = "フルアクセスを許可してください（設定 → 一般 → キーボード）"
            return
        }
        guard let current = source else {
            message = "翻訳したい日本語を入力するか、範囲選択してください"
            return
        }
        guard !targets.isEmpty else {
            message = "アプリ本体で翻訳先の言語を選んでください"
            return
        }
        message = nil
        let settings = AppSettings.shared
        let translator = DeepLTranslator(apiKey: settings.apiKey, formality: settings.formality)

        translatedSource = current
        rows = targets.map { ResultRow(language: $0, state: .loading) }
        translateTask?.cancel()
        translateTask = Task {
            let results = await translator.translate(current.text, to: targets)
            guard !Task.isCancelled else { return }
            rows = results.map { lang, result in
                switch result {
                case let .success(translated):
                    return ResultRow(language: lang, state: .done(translated))
                case let .failure(error):
                    return ResultRow(language: lang, state: .failed(error.localizedDescription))
                }
            }
        }
    }

    /// 翻訳結果で元の日本語を置き換える。
    func replace(with translation: String) {
        guard let proxy = proxy?(), let source = translatedSource else { return }
        switch source.origin {
        case .selection:
            // 選択中なら insertText だけで置き換わる
            if proxy.selectedText != source.text {
                message = "選択が変わったため、カーソル位置に挿入しました"
            }
            proxy.insertText(translation)
        case let .beforeCursor(count):
            // 入力欄の中身が翻訳した時から変わっていないか確かめてから消す
            if proxy.documentContextBeforeInput?.hasSuffix(source.text) == true {
                for _ in 0..<count { proxy.deleteBackward() }
                proxy.insertText(translation)
            } else {
                proxy.insertText(translation)
                message = "元の文が変わっていたため、カーソル位置に挿入しました"
            }
        case .clipboard:
            proxy.insertText(translation)
        }
        rows = []
        translatedSource = nil
        refreshSource()
    }

    /// 元の文は残したまま、カーソル位置に翻訳を足す。
    func insert(_ translation: String) {
        guard let proxy = proxy?() else { return }
        proxy.insertText(translation)
    }

    func copy(_ translation: String) {
        UIPasteboard.general.string = translation
        message = "コピーしました"
    }

    func clearResults() {
        translateTask?.cancel()
        rows = []
        translatedSource = nil
        message = nil
        refreshSource()
    }
}
