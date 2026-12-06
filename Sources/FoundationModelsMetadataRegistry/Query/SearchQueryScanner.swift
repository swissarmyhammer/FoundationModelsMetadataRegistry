/// One token of the text of a query.
struct SearchQueryToken: Equatable {
  /// The kind of a token.
  enum Kind: Equatable {
    /// `(`.
    case open

    /// `)`.
    case close

    /// `&&`.
    case and

    /// `||`.
    case or

    /// `!`, or a `-` that touches its term.
    case not

    /// A text in quotes.
    case phrase(String)

    /// A text with no sigil and no key.
    case word(String)

    /// A sigil and its value.
    case sigil(SearchQuerySigil, value: String)

    /// `key:value`. The key is in lower case. The value can be empty.
    case field(key: String, value: String)
  }

  /// The kind.
  let kind: Kind

  /// The token as the query writes it.
  let source: String

  /// The place of the token in the query, in characters.
  let position: Range<Int>
}

/// The character before a value that gives the value a meaning.
enum SearchQuerySigil: Character, CaseIterable {
  /// A tag.
  case tag = "#"

  /// The id of an item.
  case id = "^"

  /// A cross reference.
  case reference = "@"
}

/// Cuts the text of a query into tokens.
struct SearchQueryScanner {
  /// The character that starts and ends a phrase.
  private static let quote: Character = "\""

  /// The character between a key and a value.
  private static let keySeparator: Character = ":"

  /// The characters of the query.
  private let characters: [Character]

  /// The index of the next character.
  private var index = 0

  /// The count of groups that are open.
  private var openGroups = 0

  /// The tokens so far.
  private var tokens: [SearchQueryToken] = []

  /// Makes a scanner.
  ///
  /// - Parameter text: the text of a query.
  private init(_ text: String) {
    characters = Array(text)
  }

  /// The tokens of `text`, in order. A lone `-` and an empty phrase give no
  /// token.
  ///
  /// - Parameter text: the text of a query.
  /// - Returns: the tokens.
  /// - Throws: `unmatchedClose` for a `)` with no `(`.
  static func tokens(of text: String) throws(SearchQueryError) -> [SearchQueryToken] {
    var scanner = SearchQueryScanner(text)
    while scanner.index < scanner.characters.count {
      try scanner.readToken()
    }
    return scanner.tokens
  }

  /// The character at an offset from the next character, or `nil` at the end.
  private func peek(_ offset: Int = 0) -> Character? {
    let place = index + offset
    return place < characters.count ? characters[place] : nil
  }

  /// The operator "and".
  private static let andOperator = "&&"

  /// The operator "or".
  private static let orOperator = "||"

  /// Reads white space or one token.
  private mutating func readToken() throws(SearchQueryError) {
    let start = index
    switch characters[index] {
    case let character where character.isWhitespace:
      index += 1
    case "(":
      openGroups += 1
      add(.open, length: 1)
    case ")":
      guard openGroups > 0 else {
        throw SearchQueryError(problem: .unmatchedClose, term: ")", position: start..<(start + 1))
      }
      openGroups -= 1
      add(.close, length: 1)
    case "&" where peek(1) == "&":
      add(.and, length: Self.andOperator.count)
    case "|" where peek(1) == "|":
      add(.or, length: Self.orOperator.count)
    case "!":
      add(.not, length: 1)
    case "-":
      readDash()
    case Self.quote:
      let text = readQuoted()
      if !text.isEmpty { append(.phrase(text), from: start) }
    default:
      readWord()
    }
  }

  /// Reads a `-`: a not when it touches a term, else nothing.
  private mutating func readDash() {
    let next = peek(1)
    if next == nil || next == ")" || next?.isWhitespace == true {
      index += 1
    } else {
      add(.not, length: 1)
    }
  }

  /// Reads a text in quotes, from the first quote to the next one or to the
  /// end of the query.
  ///
  /// - Returns: the text, with one space for each run of white space.
  private mutating func readQuoted() -> String {
    index += 1
    let start = index
    while let character = peek(), character != Self.quote { index += 1 }
    let text = String(characters[start..<index])
    if index < characters.count { index += 1 }
    return text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
  }

  /// Reads a word, a sigil term or a field term.
  ///
  /// A word can have parentheses that it opens itself, as `main()`. A value
  /// can be in quotes, directly after the sigil or the `:`.
  private mutating func readWord() {
    let start = index
    var openInWord = 0
    while let character = peek(), !character.isWhitespace, character != Self.quote {
      if character == "&" && peek(1) == "&" || character == "|" && peek(1) == "|" { break }
      if character == "(" { openInWord += 1 }
      if character == ")" {
        if openInWord == 0 && openGroups > 0 { break }
        openInWord = max(0, openInWord - 1)
      }
      index += 1
    }
    let text = String(characters[start..<index])
    guard peek() == Self.quote else {
      append(Self.kind(of: text), from: start)
      return
    }
    if let sigil = Self.sigil(of: text), text.count == 1 {
      let value = readQuoted()
      append(value.isEmpty ? .word(text) : .sigil(sigil, value: value), from: start)
    } else if case .field(let key, "") = Self.kind(of: text) {
      append(.field(key: key, value: readQuoted()), from: start)
    } else {
      append(Self.kind(of: text), from: start)
    }
  }

  /// The sigil at the start of a text.
  private static func sigil(of text: String) -> SearchQuerySigil? {
    text.first.flatMap(SearchQuerySigil.init(rawValue:))
  }

  /// The starts of a value with no quotes that make the whole text a word: the
  /// rest of `://` in a URL, and the rest of `::` in a name of code.
  private static let wordValueStarts = ["//", ":"]

  /// What a text with no quotes is.
  ///
  /// - Parameter text: the text. Not empty.
  /// - Returns: a sigil term, a field term, or a word. A text of only one
  ///   repeated sigil, as `##`, is a word. So is a URL, as `http://x.com`,
  ///   and a name with `::`, as `std::vector`.
  private static func kind(of text: String) -> SearchQueryToken.Kind {
    if let sigil = sigil(of: text), !text.allSatisfy({ $0 == sigil.rawValue }) {
      return .sigil(sigil, value: String(text.dropFirst()))
    }
    guard let separator = text.firstIndex(of: keySeparator), isKey(text[..<separator]) else {
      return .word(text)
    }
    let value = text[text.index(after: separator)...]
    guard !wordValueStarts.contains(where: value.hasPrefix) else { return .word(text) }
    return .field(key: text[..<separator].lowercased(), value: String(value))
  }

  /// Whether a text can be a key: a letter, then letters, digits, `_`, `-`
  /// and `.`.
  private static func isKey(_ text: Substring) -> Bool {
    guard text.first?.isLetter == true else { return false }
    return text.allSatisfy { $0.isLetter || $0.isNumber || "_-.".contains($0) }
  }

  /// Adds a token of the next characters.
  private mutating func add(_ kind: SearchQueryToken.Kind, length: Int) {
    let start = index
    index += length
    append(kind, from: start)
  }

  /// Adds a token that ends before the next character.
  private mutating func append(_ kind: SearchQueryToken.Kind, from start: Int) {
    tokens.append(
      SearchQueryToken(
        kind: kind, source: String(characters[start..<index]), position: start..<index))
  }
}
