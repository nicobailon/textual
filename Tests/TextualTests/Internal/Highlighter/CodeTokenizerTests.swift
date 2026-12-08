import Foundation
import Testing

@testable import Textual

struct CodeTokenizerTests {
  @Test
  @available(watchOS, unavailable)
  func tokenize() async {
    // given
    let tokenizer = CodeTokenizer()

    // when
    let tokens: [CodeToken] =
      if let tokenizer {
        await tokenizer.tokenize(
          code: "let greeting = \"Hello, world!\"",
          language: "swift"
        )
      } else {
        []
      }

    // then
    #expect(tokenizer != nil)
    #expect(
      tokens == [
        .init(content: "let", type: .keyword),
        .init(content: " greeting ", type: .plain),
        .init(content: "=", type: .operator),
        .init(content: " ", type: .plain),
        .init(content: "\"Hello, world!\"", type: .string),
      ]
    )
  }

  @Test
  @available(watchOS, unavailable)
  func tokenizeUnsupportedLanguage() async {
    // given
    let tokenizer = CodeTokenizer()

    // when
    let tokens: [CodeToken] =
      if let tokenizer {
        await tokenizer.tokenize(
          code: "let greeting = \"Hello, world!\"",
          language: "unsupported"
        )
      } else {
        []
      }

    // then
    #expect(tokenizer != nil)
    #expect(
      tokens == [
        .init(content: "let greeting = \"Hello, world!\"", type: .plain)
      ]
    )
  }

  @MainActor @Test func sharedStartsOffTheMainThread() async {
    let code = AttributedString("let x = 1")
    let model = HighlightedTextFragment.Model()

    await model.tokenize(content: code[code.startIndex..<code.endIndex], languageHint: "swift")

    #expect(CodeTokenizer.sharedBuiltOnMainThread == false)
    #expect(model.tokens.count > 1)
  }

  @MainActor @Test func cancelledTokenizeLeavesPlainCode() async {
    let code = AttributedString("let x = 1")
    let model = HighlightedTextFragment.Model()

    let task = Task { await model.tokenize(content: code[code.startIndex..<code.endIndex], languageHint: "swift") }
    task.cancel()
    await task.value

    #expect(model.tokens == [CodeToken(content: "let x = 1", type: .plain)])
  }
}
