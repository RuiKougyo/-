import Foundation

/// キーボードから「どの日本語を翻訳するか」を決めるための純粋なロジック。
enum SourceText {
    enum Origin: Equatable {
        /// 選択中の文字列（insertText で置き換わる）
        case selection
        /// カーソル直前の文字列（deleteBackward で消してから入れる）
        case beforeCursor(characterCount: Int)
        /// クリップボード（入力欄は消さない）
        case clipboard
    }

    /// 翻訳対象を取り出す。
    /// 優先順: 選択範囲 → カーソル前の最後の段落
    static func extract(selected: String?, beforeInput: String?) -> (text: String, origin: Origin)? {
        if let selected, !selected.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return (selected, .selection)
        }
        guard let beforeInput else { return nil }
        let paragraph = lastParagraph(of: beforeInput)
        guard !paragraph.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        return (paragraph, .beforeCursor(characterCount: paragraph.count))
    }

    /// 最後の改行より後ろ（＝カーソルがある段落の、カーソルより前の部分）を返す。
    /// カーソルが改行の直後にあるときは空文字になる。
    static func lastParagraph(of text: String) -> String {
        guard let newline = text.lastIndex(where: \.isNewline) else { return text }
        return String(text[text.index(after: newline)...])
    }
}
