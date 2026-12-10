# The query syntax of the metadata search

This document is the one definition of the query syntax. It is the same for each noun: a session, a skill, an agent, a rule, a task, a file, and each noun that comes later.

No noun has a query parser, a list of keys, or a filter of its own. A noun gives the metadata of its items to this package, and gives the text of a query to the search. It does nothing more with that text.

The decisions here are from the user, 2026-12-06. The contract of the tools and the endpoints is in `TestudoApp/features/catalog-contract.md`, section "The search".

State: `SearchQuery(parsing:timeZone:)` reads this syntax, and `MetadataSearcher.search(query:filter:limit:snippetLength:cursor:visible:)` applies it.

The description of a tool takes the syntax from the code, and does not write its own text: `SearchQuery.syntaxSummary` for the query parameter, `SearchQuery.syntaxGuide` for the full guide, and `SearchQuery.syntaxText(keys:dateKeys:)` for the `filter` of one list, with only the terms of the keys of its items. Each text comes from one set of forms and rules. A test compares that set with the tables and the rules of this document, and parses an example of each form.

## The metadata of an item

A term of a query reads the metadata of an item. The metadata is general:

| Metadata | Meaning |
|---|---|
| `id` | The id of the item. |
| `name` | The display name. A noun maps its own name to it: the `title` of a session is its `name`. |
| `description` | The description. |
| `tags` | A list of tags. Two tags are compared by the tag rule (see "The rules"). |
| `aliases` | The other names of the item. |
| `created`, `updated` | The dates of the item. |
| `trashed` | True when the item is in the Trash. Each catalog hides such an item by default (see "The default query of a catalog"). |
| Each other key | The YAML metadata of the item as it is, and each fact that the noun has as data, for example `layer` or `folder`. A value is a text, a number, true or false, a date, or a list of these. |
| Cross references | The other items that this item refers to. Each one has the noun, the id and the moniker of the other item, and can have a role. |

An item with no metadata is searched through its text only.

### A reference to another noun

An item that names an item of another noun, for example the agent of a session, gives three keys through the one helper `SearchMetadata.noun(_:id:name:)`: `<noun>.id` (the id), `<noun>.name` (the display name), and `<noun>` (both). So `agent:<text>` matches the name or the id, `agent.id:<text>` only the id, and `agent.name:<text>` only the name. No noun writes its own form of these keys.

### The keys of a session

`SearchableSession` wraps a `SessionSummary` of FoundationModelsExtras. It is the one set of session keys for each package:

| Key | Value |
|---|---|
| `id` | The session id. |
| `name`, `title` | The title, when the session has one. |
| `agent`, `agent.id`, `agent.name` | The agent of the session (see "A reference to another noun"). |
| `workingDirectory` | The path of the working folder. |
| `tags` | The tags. |
| `kind`, `state`, `origin` | The kind, the work state, and how the session started, for example `kind:subagent`, `state:needsInput`, `origin:tool`. |
| `parentID`, `startedBy` | The id of the parent session, and of the session that started it. |
| `created`, `updated` | The start and the last change of the session. |
| `pinnedAt`, `lastUsedAt` | The time of the pin and of the last use, when they are set. |
| `trashed` | True when the session is in the Trash (it has a `trashedAt`). The default `not:trashed` hides it. |

The long texts (the slug, the recap and the last summary) are not keys. The host keeps them as the body of its own search item.

### The metadata of the parent

Many items can be a part of one other item, for example the messages of a session. The session is their parent: the cross reference with the role `parent`. The facts of the session are kept one time, and not on each message.

- The noun names the keys that its items take from their parent, for example `archived`, `tags` and `folder` (`SearchableMetadata.keysFromParent`). A key that it does not name never comes from the parent. So a message with no `updated` has none, and `after:` does not match it.
- The item wins. When the item has the key, the value of the parent is not read. The two are never joined.
- This applies to each term with a key, to `is:`, `not:` and the dates, and to the default query. It does not apply to `@x`, which reads the references of the item itself.
- The ranking does not read the parent. The parent of a parent is not read.
- When the searcher does not have the parent, the item has only its own metadata.

## Short metadata and long text

An item has two kinds of text, and each ranking signal reads the kind that it is good on.

| Kind | What | Signals |
|---|---|---|
| Short metadata | `id`, `name`, `tags`, `aliases`, and each other text value of the metadata | The trigram signal, and the exact tests of the terms. No embedding and no BM25. |
| Long text | `description` and the body of the item | BM25 and the embedding. No trigram. |

The trigram signal compares the query with each short text alone, and the best one counts. A short text counts only when a word of the query finds it: a word of the text is the query word, contains it, or is one edit from it (a letter that is absent, added or wrong, or two letters that change places), and the two words share a trigram. A word of the text that is inside a longer query word is not found, so `commit` does not find the value `MIT`, and `commits` does not find `commit`. A value of fewer than three letters is found only by the equal word. The embedding compares it with each part of the long text, and the best part counts. A query that is longer than the input limit of the embedder is also cut into parts. The best pair of a query part and a text part counts. An item with no long text is not embedded: it is found by its short metadata only.

The items that have each rare word of the query come first. A word is a whole word of a short text or of the long text. A word is rare when fewer than one half of the long texts have it: then its weight in the first BM25 is above zero. So `what`, `is` and `it` do not put a long text first when they are in most texts. A query with no rare word puts no item first. This applies when the BM25 signal and the trigram signal are both in use. With one of them alone, the caller asks for the order of that signal.

Then the order comes from the rule "best kind". An item has one value from its rank in the trigram list, and one value from its ranks in the lists of the long text. The better one counts. Thus an item with only short metadata is not behind an item that is in more lists. When two items have the same value, the one that is earlier in the catalog comes first. The source of these rules is the measurements in `Benchmarks/Results/2026-12-06-mixed-catalog` and `Benchmarks/Results/2026-12-07-short-text-and-order`.

A paraphrase shares no word with the item that it means. The retrieval tier is weak for it with each rule that was measured. The selection tier and the decision tier are for such a query.

A search result is the items in their order. It has no score, and a caller must not make a score or a threshold of its own.

## The terms

| Term | Meaning |
|---|---|
| `word` | A plain word. It goes into the ranking. Inside an "or" or a "not", it is also a test of the text. |
| `"two words"` | A phrase. The text of a match must have these words one after the other. It also goes into the ranking. |
| `#<tag>` | The items with this tag. The same as `tags:<tag>`. Letter case does not count, and a space, a `-` and a `_` are the same: `#bug-fix` finds `Bug Fix`. |
| `^<id>` | The item with this id. The same as `id:<id>`. |
| `@<moniker or id>` | A cross reference. The items that refer to the item with this moniker or this id. The other item can be of any noun. |
| `<key>:<value>` | The items whose metadata `key` has this value. |
| `after:<date>`, `before:<date>` | A range on `updated`. `after:` includes its day, and `before:` does not. |
| `created:<date>`, `updated:<date>` | A date, or a range with `..`. The two days are in the range. One of them can be absent: `updated:2026-12-01..`. |
| `is:<key>` | The key is true. The same as `<key>:true`. |
| `not:<key>` | The key is false, or the item does not have the key. |

## The booleans

The booleans are general. They apply to each term.

| Form | Meaning |
|---|---|
| `a b` | And. A space between two terms is "and". |
| `a && b` | And. |
| `a \|\| b` | Or. |
| `!a`, `-a` | Not. |
| `( a b )` | A group. |

- "Not" binds before "and", and "and" binds before "or": `a b || !c` is `(a b) || (!c)`.
- The words `and`, `or` and `not`, in lower case or in upper case, are also operators, but only beside structured terms. A structured term has a sigil or a key, or is a group. `and` and `or` are operators between two of them, and `not` is one before one of them. So `#bug or #ui` has an operator, and `search and replace` and `not found` have only plain words. `And`, `Or` and `Not` are always plain words.
- A `-` must touch its term. A `-` alone is ignored, and `follow-up` is one word.
- Each term applies, so `from:user from:tool` needs the two values. Write `from:user || from:tool` for one of them.

## The cross reference

`@` is one mechanism for each noun. An item gives its cross references as metadata, and `@x` matches each item that refers to `x`.

| Query | Result |
|---|---|
| `@todo` | The tasks that refer to the column `todo`. |
| `@alice` | The tasks that refer to the person `alice`. |
| `@<session>` | The messages that refer to that session. |
| `@<marketplace>` | The skills and the agents that refer to that marketplace. |

Thus the task filter needs no separate form for a column: a column is `@<column>`.

A moniker can name more than one item, for example a column and a person with the same name. `@x` then matches the references to each of them. To select one, use the noun or the role of the reference as a key: `column:todo`, `assignee:alice`, `parent:<id>`.

`@x` does not match the item `x` itself, because an item does not refer to itself. `^x` gives the item `x`, and `@x || ^x` gives the item and the items that refer to it. A search that groups its matches by their parent names the parent of each group, so `@<session>` shows the session as the parent of its messages. The parent is then the reference that the messages give. It is not a match.

A name that no item refers to is not an error. `@x` then matches no item, and `-@x` excludes no item. This is also true when no item of the catalog has a cross reference.

## The rules

- The keys are in any letter case.
- A match of a text value does not use letter case. For a list, a match of one value of the list is a match.
- A term in quotes is a phrase. It is not a field term. A quote with no closing quote makes a phrase to the end of the query.
- A value can be in quotes, directly after its sigil or its `:`. Example: `@"Fix login"`, `#"two words"`, `folder:"/Users/me/my app"`.
- A key starts with a letter. It has letters, digits, `_`, `-` and `.`. A `.` is between the keys of nested YAML maps: `metadata.author:me`.
- A term with a sigil (`#x`, `^x`, `@x`) is never a plain word, and its meaning does not depend on the items of the catalog. When no item has the tag, the id or the cross reference, the term matches no item, and its exclusion excludes no item. To search for the word, write it in quotes: `"@Test"`, `"#include"`.
- A term is `key:value` when a key, a `:` and a value follow each other with no space, and the value does not start with `//` or `:`. This depends only on the text of the query, and not on the items of the catalog. So `http://example.com` and `std::vector` are plain words, and `error: text` is the two words `error:` and `text`. A value in quotes can start with any character: `link:"//host/a"`.
- `error:x` is always a test of the key `error`. When no item has the key, the term matches no item. The page of the search then names the key in `unknownKeys`, so the caller can tell the person why, and can show the form in quotes: `"error:x"`.
- `unknownKeys` has the metadata keys that the query names and no visible item has. A key that an item takes from its parent is a key of the item. This includes the keys of `is:`, `not:` and the dates, and `tags` for `#x`. It does not have a value: `#x` is not in it when an item has another tag, and `@x` is never in it.
- The date form is `YYYY-MM-DD`. A day starts at midnight of the time zone of the caller.
- Two tags are the same when they differ only in letter case and in their separators. A space, a `-`, a `_` and each other white space are one separator, a run of separators is one, and a separator at the start or at the end does not count. Each other character stays: `Bug Fix`, `bug-fix` and `bug_fix` are one tag, and `c++`, `c#` and `c` are three tags. The rule is `TagKey` of FoundationModelsExtras, and it is the rule of each noun.
- A query with field terms and no plain word is valid. It gives the items that pass, the newest `updated` first.
- A query with no plain word outside each "or" and each "not" gives each item that passes. The items that the ranking does not find come last, the newest `updated` first. So `login || #bug` also gives a bug with no word `login`.
- A date can also be a text in the metadata: a day in the form `YYYY-MM-DD`, or an ISO 8601 time.
- The terms apply inside the search, before the limit cuts the matches. So a page is full when enough items pass, and no caller filters after the search.
- A query has no limit of depth or of length. A client writes the query, so a deep one must not stop the process: the parsed query is a flat list, and no step that reads it is recursive. A host that changes the terms of a query, for example a name into the ids of its items, uses `SearchQuery.Expression.replacingTerms(with:)` with a closure: one pass, with no recursion. A package that reads the terms uses `SearchQuery.Expression.terms`, and writes no recursive function.
- The same expression can test one item with no index and no ranking. A change feed and a history use this. Each plain word is then a test of the text, and a term whose key the item does not have is a miss. The last plain word also passes as the start of a word (see "Match as you type").

## The errors

A query that does not parse gives an error with the problem, the term and its position. The problems are: no term in the query, no term beside an operator, a `)` with no `(`, a key of the syntax with no value (`after:`), a wrong date, and a range that ends before it starts.

The END of a text is different, because a person still types it (the rule "Match as you type"; the decision of the coordinator, 2026-12-09). At the end only, and for each query:

- An operator with no term after it is ignored: `plan ||`, `plan &&` and `plan -` are `plan`.
- A word operator after a structured term is ignored: `#bug or` is `#bug`. After a plain word, `or` is a word, as in the middle: `plan or` has two words.
- A key of the syntax with no value is ignored: `plan after:` is `plan`. Another key with no value is a plain word, as in the middle: `plan error:` has the word `error:`.
- A `(` with nothing after it is ignored, and each `(` that is still open at the end closes: `plan (#bug` is `plan (#bug)`. This is the rule of an open quote, which makes a phrase to the end.
- The same text in the middle of the query is still an error: `(plan || ) x` and `after: plan` give the errors above. So the error `a ( with no )` no longer occurs.
- A text with nothing left, for example `||`, gives "no term in the query".

A word can have the parentheses that it opens, so `main()` is one word.

## A list with a filter

Each list of each noun takes a `filter`: a query that is only a test. The one function for it is `SearchQuery.listPage(of:filter:order:request:list:parts:timeZone:parent:canSeeTarget:)`. It parses the filter, keeps each item that passes `SearchQuery.matches(_:defaultQuery:parent:canSeeTarget:)` (so an item in the Trash shows only for a filter that names `trashed`), puts the filter into the identity of the list (`filter=<text>`, trimmed at the ends; no filter and a blank filter are one list), and gives the page through `ListPaging.page` of FoundationModelsExtras. An empty page of a filter gives the `unknownKeys` of the filter: each key that the filter names and no item of the list has, with the same rule as the `unknownKeys` of a search. A page with items gives none. A filter that does not parse gives `SearchQueryError`, a `CodedError` with the one code `INVALID_QUERY`. A problem with a place in the query gives the place at the end of the message (" The place in the query is <start>..<end>.") and as `start` and `end` in `extensionFields`: `start` is the first character and `end` is the character after the last, counted from 0. An empty query and a search that asks for the Trash have no place. No noun writes its own code or its own parse of a filter.

### Match as you type

A person types a list filter in a box, and the list follows each key. So when the query tests one item (`SearchQuery.matches`: a list filter, and also a change feed and a history, so that a feed agrees with its list), the last term of the query, when it is a plain word and no "not" contains it, also passes as the start of a word: `rev` finds `review`, and `bug fix` finds `bug fixes`. This is the decision of the user (2026-12-09).

- Each other word is a whole word: `rev fix` needs the whole word `rev`.
- The last word in an "or" is also the last term: `zzz || rev` finds `review`.
- A negated last word is a whole word: `-rev` excludes only the word `rev`, not `review`.
- A word in a phrase is a whole word, also the last one: `"code rev"` needs `code rev`.
- `#tag`, `key:value`, `@x` and each other structured term stay exact. A last term that is not a plain word gives no start match: in `rev #bug`, `rev` is a whole word.
- The start match reads the name, the other short texts and the long text of the item. The id stays a whole word: a person does not type an id, and `01` is the start of each ULID.
- A term of the default query of a catalog never gets the start match.
- The search does not use this rule. It ranks with its own signals: in the search, a part of a word finds a short text (see "Short metadata and long text").

## What is not in the query

Two things are not a part of the syntax. They are the same for each noun.

- **Access.** The caller gives the items that the viewer can see. A query cannot change this.
- **A value that depends on the caller.** The caller resolves it before the search. Example: `folder:.` is the folder of the caller, and the caller writes the full path into the query.

## The default query of a catalog

A catalog can have a default query, as data. It applies when the query does not name its key. When it has more than one term, each term applies or not on its own. Example: the catalog of the sessions has `not:archived`, so an archived session shows only for `is:archived`. This is data of the catalog. It is not code of a noun.

Each catalog also has the default `not:trashed`: an item in the Trash is not in a search or a list, and `is:trashed` lists the Trash. The registry adds this term, so no noun writes it. A query that names `trashed` turns it off: `is:trashed || not:trashed` gives each item. A change feed (`SearchQuery.matches(_:)`) does not have this default, because it must see the move of an item into the Trash; a list does not show the item after the move.

The Trash is a list, not a search. A package gives only live items to the search index. A searcher that a package makes with its plural (`MetadataSearcher(…, nouns: "skills")`) refuses a `search` or a `searchGroups` whose query or filter asks for the Trash: it throws `SearchQueryError` with `.trashIsAList`, whose message is the corrective of `Trash.searchCorrective(nouns:)` of FoundationModelsExtras, for example "The Trash is a list: use list skills with is:trashed." Each term that names `trashed` asks for the Trash, except a plain `not:trashed`, which is the default. A searcher with no plural does not refuse: its page has `namesTrash`. A list filter (`SearchQuery.matches(_:defaultQuery:parent:canSeeTarget:)`) is never refused.

The same rule applies to one item with no index: `SearchQuery.matches(_:defaultQuery:parent:canSeeTarget:)` uses the code of the search. No caller applies a default query on its own.

A search can also take a `filter:`: a second query that is only a test, as in `SearchQuery.matches(_:defaultQuery:parent:canSeeTarget:)`. An item that does not pass it is not in the result, and its plain words do not rank. The cursor is tied to the query and to the filter, and `unknownKeys` has the keys of the two.

A cursor holds the matches or the groups that the pages before gave. The next page ranks the catalog again with no such match or group, so a change of the catalog between two pages gives no match two times, and loses only a removed match. The cost: the cursor grows by one page of ids for each page. A search takes `list:`, the `PageList` of FoundationModelsExtras of the list that it belongs to. A cursor opens only the list that made it: a cursor of another query, filter, kind of search or list throws `SearchCursorMismatch`, whose code is `INVALID_CURSOR`, the code of a list cursor.

The standard `search` field of each noun is `searchPage(query:filter:first:after:list:snippet:visible:canSeeTarget:)`. It gives the search as a `Page` of FoundationModelsExtras: the hits, `nextCursor`, a cursor after each hit (`Page.cursor(afterShowing:)`), `unknownKeys` and `total`. `first` is read as `PageRequest` reads it: no value gives `ListPaging.defaultSize`, and a value below 1 gives `INVALID_PAGE_SIZE`. An `after` that is not a search cursor, or a cursor of another query, filter or list, throws `PageError.invalidCursor` (`INVALID_CURSOR`), the error of each list, so no noun maps the error of a search. No noun cuts a search page on its own.

Each page has `total`: the count of the matches of this page and of each page after it. On the first page it is the count of each match of the search. It is a count, not a score. In a search with groups, it counts the matches, not the groups.

Each hit has `matchedKeys`: the metadata keys that made the item a match, sorted. They are the key of each test of the query or the filter that the item passes (`#bug` gives `tags`), and the key of each short text that a word of the query finds, with the rule of the short metadata (`id` for the id). A test below a "not", a `not:key` and the default query give no key. A match on the long text only has no key. So a client can show "matched: name" for a snippet with no marked word.

A caller that cannot see each item that a reference names gives `canSeeTarget:`. A reference to a target that the caller cannot see is removed from the item before any test, so the result is the same as if it did not exist: for each role, the id and the moniker, `@x`, `key:value`, below a "not", the keys of the parent, `unknownKeys`, the groups and the cursor. `SearchHit.metadata` has the references that the caller can show; `SearchHit.item` is the value of the caller, with each reference.

In a search with groups, an item is in the group of the parent whose id is its own id, when other items of the result refer to it as `parent`. So a session and its messages are one group.

A snippet is `.sentence`: the sentence of the long text with the most words of the query, with no count. `.characters(n)` is a part of at most `n` characters, for a caller that needs a size.

**A search is a ranking, and a list filter is a test.** With an embedder, a search ranks each item that has a vector, and a plain word excludes none of them. So a list with a `filter` uses `SearchQuery.matches(_:defaultQuery:parent:canSeeTarget:)` for each item. When the list is empty, `SearchQuery.unknownKeys(in:parents:canSeeTarget:)` gives the unknown keys, by the rule of the search, with no index.

## No old forms

There is one form for each thing. This package accepts no older form of a filter or a query, because there is nothing to be compatible with (decision of the user, 2026-12-06). The task filter forms `%<column>`, `$<project>` and `~<type>` do not exist: use `@<column>`, `@<project>` and `type:<type>`.

## Numbers

A size or a limit in this package has a named source: a real constraint, a measurement, or a decision of the user. Example: the index cuts a long text for the embedder from the real input limit of the embedder that is in use, and not from a fixed number of characters.
