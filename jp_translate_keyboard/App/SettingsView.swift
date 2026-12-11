import SwiftUI

struct SettingsView: View {
    private let settings = AppSettings.shared

    @State private var apiKey = AppSettings.shared.apiKey
    @State private var selected = AppSettings.shared.targetLanguages
    @State private var formality = AppSettings.shared.formality
    @State private var testInput = "今日はいい天気ですね。"
    @State private var testResult = ""
    @State private var testing = false

    var body: some View {
        NavigationStack {
            Form {
                if !settings.isShared { notSharedSection }
                setupSection
                apiKeySection
                languageSection
                formalitySection
                testSection
            }
            .navigationTitle("翻訳キーボード")
            .onChange(of: apiKey) { settings.apiKey = $0 }
            .onChange(of: selected) { settings.targetLanguages = $0 }
            .onChange(of: formality) { settings.formality = $0 }
        }
    }

    /// 無料の Apple ID（Sideloadly など）で入れると App Group が使えず、ここの設定はキーボードに届かない
    private var notSharedSection: some View {
        Section {
            Text("この入れ方では、ここでの設定がキーボードに届きません。キーボードを開き、右上の ⚙ からAPIキーと言語を設定してください。\n（このページの「動作テスト」は使えます）")
                .font(.footnote)
        } header: {
            Label("キーボード側で設定してください", systemImage: "exclamationmark.triangle")
        }
    }

    private var setupSection: some View {
        Section("はじめに") {
            VStack(alignment: .leading, spacing: 6) {
                Text("1. 「設定」アプリ → 一般 → キーボード → キーボード → 新しいキーボードを追加 →「翻訳キーボード」")
                Text("2. 追加した「翻訳キーボード」をタップし、「フルアクセスを許可」をオン（翻訳サーバーとの通信に必要です）")
                Text("3. 下にDeepLのAPIキーを入力し、翻訳先の言語を選びます")
            }
            .font(.footnote)
            Button("「設定」アプリを開く") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
        }
    }

    private var apiKeySection: some View {
        Section {
            SecureField("DeepL 認証キー", text: $apiKey)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
        } header: {
            Text("DeepL APIキー")
        } footer: {
            Text("DeepLの「API Free」プランなら月50万文字まで無料です。末尾が「:fx」のキーは自動で無料版のサーバーを使います。")
        }
    }

    private var languageSection: some View {
        Section {
            ForEach(selected) { lang in
                Label(lang.displayName, systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.tint)
            }
            .onMove { selected.move(fromOffsets: $0, toOffset: $1) }
            .onDelete { selected.remove(atOffsets: $0) }

            ForEach(TargetLanguage.allCases.filter { !selected.contains($0) }) { lang in
                Button {
                    selected.append(lang)
                } label: {
                    Label(lang.displayName, systemImage: "plus.circle")
                }
            }
        } header: {
            HStack {
                Text("翻訳先の言語（\(selected.count)）")
                Spacer()
                EditButton().font(.caption)
            }
        } footer: {
            Text("上から順にキーボードへ表示されます。「編集」で並べ替え・削除ができます。")
        }
    }

    private var formalitySection: some View {
        Section {
            Picker("丁寧さ", selection: $formality) {
                ForEach(Formality.allCases) { Text($0.displayName).tag($0) }
            }
        } footer: {
            Text("ドイツ語・フランス語・スペイン語など一部の言語だけに効きます。")
        }
    }

    private var testSection: some View {
        Section("動作テスト") {
            TextField("日本語を入力", text: $testInput, axis: .vertical)
            Button {
                Task { await runTest() }
            } label: {
                if testing { ProgressView() } else { Text("選んだ言語に翻訳してみる") }
            }
            .disabled(testing || selected.isEmpty)
            if !testResult.isEmpty {
                Text(testResult)
                    .font(.callout)
                    .textSelection(.enabled)
            }
        }
    }

    private func runTest() async {
        testing = true
        defer { testing = false }
        let translator = DeepLTranslator(apiKey: apiKey, formality: formality)
        let results = await translator.translate(testInput, to: selected)
        testResult = results.map { lang, result in
            switch result {
            case let .success(text): return "\(lang.shortLabel)  \(text)"
            case let .failure(error): return "\(lang.shortLabel)  ⚠️ \(error.localizedDescription)"
            }
        }.joined(separator: "\n")
    }
}
