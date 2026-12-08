import Foundation
import FoundationModelsExtras

extension SearchQuery {
  /// One page of a list with a filter. Each noun uses this function for the
  /// `filter` of its lists, so that each list parses, tests and pages a filter
  /// in the same way.
  ///
  /// - A filter that is not blank (trimmed at the ends) is parsed with
  ///   `init(parsing:timeZone:)`. A filter that does not parse throws
  ///   `SearchQueryError`, a `CodedError` with the code `INVALID_QUERY`.
  /// - Each item that passes `matches(_:defaultQuery:parent:canSeeTarget:)`
  ///   with no default query stays in the list. So the default of each
  ///   catalog applies: an item in the Trash is hidden, and only a filter that
  ///   names `trashed` (`is:trashed`) shows it. A filter that is `nil` or blank
  ///   is no filter.
  /// - The filter is a part of the identity of the list (`PageList`), so a
  ///   cursor of one filter does not open the list of another filter. A filter
  ///   that is `nil` and a blank filter are one list.
  /// - The page comes from `ListPaging.page(of:id:order:request:list:)`, with the
  ///   id of each item.
  ///
  /// - Parameters:
  ///   - items: the items of the list, in the order of `order`, or in the user
  ///     order when `order` is `nil`.
  ///   - filter: the text of the filter, or `nil`.
  ///   - order: the order of the list, or `nil` for a user order.
  ///   - request: the size and the cursor of the page.
  ///   - name: the name of the list, for example `tasks`.
  ///   - parts: each other value that changes the set or the order of the
  ///     items. The default has none.
  ///   - timeZone: the time zone in which a day of the filter starts.
  ///   - parent: the metadata of the parent of an item, or `nil`. The item takes
  ///     the keys of `SearchableMetadata.keysFromParent` from it.
  ///   - canSeeTarget: whether the caller can see the target of a reference, or
  ///     `nil` when it can see each one.
  /// - Returns: the page.
  /// - Throws: `SearchQueryError` for a filter that does not parse;
  ///   `PageError.invalidCursor` for a cursor of another list.
  public static func listPage<Item: SearchableMetadata>(
    of items: [Item],
    filter: String?,
    order: PageOrder<Item>?,
    request: PageRequest,
    list name: String,
    parts: [String] = [],
    timeZone: TimeZone = .current,
    parent: (Item) -> SearchMetadata? = { _ in nil },
    canSeeTarget: TargetVisibility? = nil
  ) throws -> Page<Item> {
    let text = Self.filterText(filter)
    let query =
      try text.map { try SearchQuery(parsing: $0, timeZone: timeZone) }
      ?? SearchQuery(expression: .and([]), timeZone: timeZone)
    let kept = items.filter {
      query.matches($0, defaultQuery: nil, parent: parent($0), canSeeTarget: canSeeTarget)
    }
    return try ListPaging.page(
      of: kept, id: \.id, order: order, request: request,
      list: Self.pageList(name, filter: text, parts: parts))
  }

  /// The text of a filter, trimmed at the ends, or `nil` for a filter that is
  /// `nil` or blank.
  private static func filterText(_ filter: String?) -> String? {
    guard let text = filter?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty
    else { return nil }
    return text
  }

  /// The identity of a list with a filter: the part `filter=<text>`, and no
  /// part for no filter.
  ///
  /// TODO: call `PageList(_:filter:parts:)` of FoundationModelsExtras when it is
  /// on its main. This is the format that the Extras session gave for it.
  private static func pageList(_ name: String, filter text: String?, parts: [String])
    -> PageList
  {
    PageList(name, parts: parts + (text.map { ["filter=\($0)"] } ?? []))
  }
}
