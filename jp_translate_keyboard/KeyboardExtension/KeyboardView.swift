import SwiftUI
import UIKit

struct KeyboardView: View {
    @ObservedObject var model: KeyboardModel
    /// 地球儀キー（UIKit のボタンでないと長押しの一覧が出せないので外から渡す）
    let globeKey: UIView?
    let onDelete: () -> Void
    let onSpace: () -> Void
    let onReturn: () -> Void

    var body: some View {
        VStack(spacing: 6) {
            if model.showingSettings {
                KeyboardSettingsPanel(model: model)
            } else {
                sourceBar
                languageBar
                resultArea
            }
            bottomRow
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: 翻訳元の文

    private var sourceBar: some View {
        HStack(spacing: 6) {
            Image(systemName: "character.bubble.ja")
                .foregroundStyle(.secondary)
            Text(model.source?.text ?? "日本語を入力してからこのキーボードに切り替えてください")
                .font(.footnote)
                .lineLimit(1)
                .truncationMode(.head)
                .foregroundStyle(model.source == nil ? .secondary : .primary)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button { model.useClipboard() } label: {
                Image(systemName: "doc.on.clipboard")
            }
            .accessibilityLabel("クリップボードの文を翻訳")
            Button { model.showingSettings = true } label: {
                Image(systemName: "gearshape")
            }
            .accessibilityLabel("設定")
        }
        .padding(.horizontal, 8)
        .frame(height: 30)
        .background(RoundedRectangle(cornerRadius: 8).fill(Color(.secondarySystemBackground)))
    }

    // MARK: 言語ボタン

    private var languageBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                chip("🌐 すべて", prominent: true) { model.translate(to: model.languages) }
                ForEach(model.languages) { lang in
                    chip(lang.shortLabel) { model.translate(to: [lang]) }
                }
            }
        }
        .frame(height: 34)
    }

    private func chip(_ title: String, prominent: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 12)
                .frame(height: 32)
                .background(Capsule().fill(prominent ? Color.accentColor : Color(.systemBackground)))
                .foregroundStyle(prominent ? Color.white : Color.primary)
                .shadow(color: .black.opacity(0.15), radius: 0, y: 1)
        }
        .buttonStyle(.plain)
    }

    // MARK: 翻訳結果

    @ViewBuilder
    private var resultArea: some View {
        if !model.hasFullAccess {
            notice("フルアクセスがオフです。\n設定 → 一般 → キーボード → キーボード → 翻訳キーボード → 「フルアクセスを許可」をオンにしてください。")
        } else if model.rows.isEmpty {
            notice(model.message ?? "言語ボタンを押すと、上の日本語を翻訳します。\n結果をタップすると元の文と置き換わります。")
        } else {
            ScrollView {
                VStack(spacing: 4) {
                    if let message = model.message {
                        Text(message).font(.caption).foregroundStyle(.secondary)
                    }
                    ForEach(model.rows) { row in
                        resultRow(row)
                    }
                }
            }
        }
    }

    private func notice(_ text: String) -> some View {
        Text(text)
            .font(.footnote)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private func resultRow(_ row: KeyboardModel.ResultRow) -> some View {
        HStack(alignment: .top, spacing: 6) {
            Text(row.language.shortLabel)
                .font(.caption.weight(.bold))
                .frame(width: 48, alignment: .leading)
            switch row.state {
            case .loading:
                ProgressView().frame(maxWidth: .infinity, alignment: .leading)
            case let .failed(error):
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .frame(maxWidth: .infinity, alignment: .leading)
            case let .done(text):
                Button { model.replace(with: text) } label: {
                    Text(text)
                        .font(.callout)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.plain)
                .accessibilityHint("元の日本語と置き換えます")

                Menu {
                    Button("元の文と置き換える", systemImage: "arrow.left.arrow.right") { model.replace(with: text) }
                    Button("カーソル位置に追加", systemImage: "plus") { model.insert(text) }
                    Button("改行して追加", systemImage: "return") { model.insert("\n" + text) }
                    Button("コピー", systemImage: "doc.on.doc") { model.copy(text) }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .font(.title3)
                }
            }
        }
        .padding(8)
        .background(RoundedRectangle(cornerRadius: 8).fill(Color(.systemBackground)))
    }

    // MARK: 最下段のキー

    private var bottomRow: some View {
        HStack(spacing: 6) {
            if let globeKey {
                UIViewWrapper(view: globeKey).frame(width: 44)
            }
            key(systemImage: "xmark.circle") { model.clearResults() }
                .frame(width: 44)
                .accessibilityLabel("翻訳結果を消す")
            key(title: "空白", action: onSpace)
            key(systemImage: "delete.left", action: onDelete)
                .frame(width: 52)
            key(systemImage: "return", action: onReturn)
                .frame(width: 60)
        }
        .frame(height: 42)
    }

    private func key(title: String? = nil, systemImage: String? = nil, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Group {
                if let systemImage { Image(systemName: systemImage) } else { Text(title ?? "") }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(RoundedRectangle(cornerRadius: 6).fill(Color(.systemBackground)))
            .shadow(color: .black.opacity(0.2), radius: 0, y: 1)
        }
        .buttonStyle(.plain)
    }
}

/// キーボードの中の設定画面。
/// 無料の Apple ID で入れたときはアプリ本体の設定がキーボードに届かないことがあるので、ここでも設定できるようにする。
private struct KeyboardSettingsPanel: View {
    @ObservedObject var model: KeyboardModel

    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Text("設定").font(.headline)
                Spacer()
                Button("完了") { model.showingSettings = false }
                    .font(.headline)
                    .disabled(!model.hasAPIKey)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    apiKeySection
                    languageSection
                    formalitySection
                }
            }
        }
        .padding(8)
        .background(RoundedRectangle(cornerRadius: 8).fill(Color(.secondarySystemBackground)))
    }

    private var apiKeySection: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("DeepL APIキー").font(.subheadline.weight(.semibold))
                Spacer()
                Text(model.hasAPIKey ? "✅ 設定済み" : "⚠️ 未設定").font(.caption)
            }
            Button {
                model.pasteAPIKey()
            } label: {
                Label("コピーしたキーを貼り付けて保存", systemImage: "doc.on.clipboard")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            Text(model.message ?? "DeepLのサイトでAPIキーをコピーしてから、上のボタンを押してください。")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }

    private var languageSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("翻訳先の言語（タップで選択／解除）").font(.subheadline.weight(.semibold))
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 4)], spacing: 4) {
                ForEach(TargetLanguage.allCases) { lang in
                    let on = model.languages.contains(lang)
                    Button { model.toggleLanguage(lang) } label: {
                        Text(lang.shortLabel)
                            .font(.caption.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 30)
                            .background(RoundedRectangle(cornerRadius: 6)
                                .fill(on ? Color.accentColor : Color(.systemBackground)))
                            .foregroundStyle(on ? Color.white : Color.primary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(lang.displayName)
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
        }
    }

    private var formalitySection: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("丁寧さ（独・仏・西などのみ）").font(.subheadline.weight(.semibold))
            Picker("丁寧さ", selection: Binding(get: { model.formality }, set: { model.setFormality($0) })) {
                ForEach(Formality.allCases) { Text($0.displayName).tag($0) }
            }
            .pickerStyle(.segmented)
        }
    }
}

/// UIKit のビューを SwiftUI の中に置くための入れ物
private struct UIViewWrapper: UIViewRepresentable {
    let view: UIView
    func makeUIView(context: Context) -> UIView { view }
    func updateUIView(_ uiView: UIView, context: Context) {}
}
