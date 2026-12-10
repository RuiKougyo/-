import XCTest
@testable import TranslateKeyboard

final class SourceTextTests: XCTestCase {
    func testSelectionWins() {
        let r = SourceText.extract(selected: "こんにちは", beforeInput: "前の文")
        XCTAssertEqual(r?.text, "こんにちは")
        XCTAssertEqual(r?.origin, .selection)
    }

    func testBeforeCursorUsesLastParagraph() {
        let r = SourceText.extract(selected: nil, beforeInput: "一行目\n二行目です")
        XCTAssertEqual(r?.text, "二行目です")
        XCTAssertEqual(r?.origin, .beforeCursor(characterCount: 5))
    }

    func testCursorRightAfterNewlineGivesNothing() {
        XCTAssertNil(SourceText.extract(selected: nil, beforeInput: "一行目\n"))
    }

    func testBlankSelectionFallsBackToBeforeCursor() {
        let r = SourceText.extract(selected: "  ", beforeInput: "ありがとう")
        XCTAssertEqual(r?.origin, .beforeCursor(characterCount: 5))
    }

    func testEmojiCountedAsOneCharacter() {
        let r = SourceText.extract(selected: nil, beforeInput: "よろしく👍🏻")
        XCTAssertEqual(r?.origin, .beforeCursor(characterCount: 5))
    }
}

final class DeepLTranslatorTests: XCTestCase {
    func testFreeKeyUsesFreeEndpoint() {
        XCTAssertEqual(DeepLTranslator(apiKey: "abc:fx").endpoint.host, "api-free.deepl.com")
        XCTAssertEqual(DeepLTranslator(apiKey: "abc").endpoint.host, "api.deepl.com")
    }

    func testRequestBody() throws {
        let t = DeepLTranslator(apiKey: "k:fx", formality: .more)
        let req = try t.makeRequest(text: "こんにちは", to: .german)
        XCTAssertEqual(req.value(forHTTPHeaderField: "Authorization"), "DeepL-Auth-Key k:fx")
        let body = try JSONSerialization.jsonObject(with: req.httpBody!) as! [String: Any]
        XCTAssertEqual(body["text"] as? [String], ["こんにちは"])
        XCTAssertEqual(body["source_lang"] as? String, "JA")
        XCTAssertEqual(body["target_lang"] as? String, "DE")
        XCTAssertEqual(body["formality"] as? String, "prefer_more")
    }

    func testFormalityOmittedForUnsupportedLanguage() throws {
        let t = DeepLTranslator(apiKey: "k", formality: .more)
        let req = try t.makeRequest(text: "a", to: .englishUS)
        let body = try JSONSerialization.jsonObject(with: req.httpBody!) as! [String: Any]
        XCTAssertNil(body["formality"])
    }

    func testParse() throws {
        let json = #"{"translations":[{"detected_source_language":"JA","text":"Hello"}]}"#
        XCTAssertEqual(try DeepLTranslator.parse(Data(json.utf8)), "Hello")
        XCTAssertThrowsError(try DeepLTranslator.parse(Data("{}".utf8)))
    }
}
