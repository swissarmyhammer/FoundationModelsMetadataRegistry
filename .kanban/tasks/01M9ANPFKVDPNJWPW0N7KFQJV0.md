---
assignees:
- claude-code
comments:
- actor: claude-code
  id: 01m9anxtmd89tbxafc90vxe8n7
  text: |-
    Research (from the Extras checkout of the main checkout; the worktree pin is still resolving):
    - `SearchableMetadata` requires `var id: String`. `SessionSummary` has `public let id: ULID` (Identifiable). An extension cannot declare a second `id` of type String (invalid redeclaration). The conformance cannot compile as the card says it.
    - `kind`, `state`, `origin` are String-raw-value enums. `parentID`, `startedBy` are `ULID?`. `title` is `String?`. `pinnedAt` is `Date?`. Dates: createdAt, updatedAt, pinnedAt, lastUsedAt, archivedAt, recapAt.
    - QUERY.md says the title of a session maps to the general key `name`, and `after:`/`before:` read `updated`; the card says keys by property names (`title`, `createdAt`, `updatedAt`).
    - No `trashedAt` in this copy.
  timestamp: 2026-12-08T11:16:53.517258+00:00
- actor: claude-code
  id: 01m9ap1jzv0twr280g60fkmwfx
  text: |-
    ### implement — stuck
    - evidence: Extras pin of the worktree is main fcc36a2 (after bf18cfb). No file changed. No commit. No push.
    - BLOCKER 1 (id): `SearchableMetadata.id` is `String`. `SessionSummary.id` is `ULID`. A public `var id: String` in the registry extension compiles (a cross-module overload), but I tested it with three swiftc modules: in a host that imports Extras and the registry, `let x = summary.id` gives "ambiguous use of 'id'", and inside the registry `summary.id` means the String. So each host (Multitool, ACPAgent, Router) gets a source break. The witness must be public, so the overload cannot be hidden. A person must decide: accept the overload, change `SessionSummary.id` in Extras, or use a wrapper type in place of a direct conformance.
    - QUESTION 2 (title): QUERY.md says the title of a session is the general key `name`. The card says the key `title`. Which? (Or both?) `title` is `String?`: no key when nil?
    - QUESTION 3 (dates): keys `createdAt`/`updatedAt` by property name, or the general keys `created`/`updated` (which `after:`, `before:`, and the newest-first order read)? Which other dates: pinnedAt, lastUsedAt, archivedAt, recapAt?
    - QUESTION 4 (enums): `kind`, `state`, `origin` are String raw-value enums. Is the value the raw value as text (`needsInput` in camel case)?
    - QUESTION 5 (parent): `parentID` and `startedBy` are `ULID?`. A text key, a `MetadataReference` (noun `session`, role `parent` for parentID; and startedBy?), or both? A reference with role `parent` also turns on `keysFromParent` and the groups.
    - QUESTION 6 (workingDirectory): `URL`. Value form: `url.path` (as QUERY.md example `folder:"/Users/me/my app"`) or the absolute URL string?
    - `trashedAt`: not on SessionSummary at fcc36a2, so `trashed` is left out.
    - next: a person answers the questions; then the work restarts.
  timestamp: 2026-12-08T11:18:56.763181+00:00
- actor: claude-code
  id: 01m9aqmkb600wc5sw33sqtpyrz
  text: |-
    ### Decisions of the coordinator (2026-12-08), taken
    - A wrapper `SearchableSession` (no direct conformance: a String `id` beside the ULID `id` breaks each host). Hosts use `Page.map`.
    - Keys: id; name and title; agent, agent.id and agent.name (`SearchMetadata.noun(_:id:name:)`); workingDirectory (the path); tags; kind, state and origin (raw values); parentID and startedBy (text); created and updated; pinnedAt and lastUsedAt; trashed (from trashedAt, Extras 5bf1fa5). No archivedAt. The long texts are not keys.
    ### commit — see the merge comment
  timestamp: 2026-12-08T11:46:48.294786+00:00
- actor: claude-code
  id: 01m9aqmt7xhb679t6f8c5dse6b
  text: |-
    ### commit — changed
    - evidence: main 26fcbdd (pushed). 472 tests passed (/tmp/sah-build-first). Review: 0 open findings (1 duplicate test call fixed).
    - next: done. Ids sent to Multitool, ACPAgent, Router, Agents, Rules, Skills, Marketplaces, Kanban and the coordinator.
  timestamp: 2026-12-08T11:46:55.357579+00:00
position_column: done
position_ordinal: d680
title: SessionSummary is SearchableMetadata, with one key for each flat filter of Multitool
---
Order of the coordinator (swissarmyhammer-92), 2026-12-08. Multitool card 01M974KAJK61GNCH94T5AQ3YH1.

- The registry declares `extension SessionSummary: SearchableMetadata` (the type is of FoundationModelsExtras, the protocol is of the registry).
- The registry names the keys. Each flat filter of Multitool maps to one: cwd→`workingDirectory`, agent→`agentID`, tag→`tags`, `kind`, `state`, parent→`parentID`, `startedBy`, `origin`, `title`, `pinnedAt`, and the dates. `trashed` comes from `trashedAt` only when Extras `trash-sessions` is on its main.
- The long texts (slug, recap, lastSummary) are NOT keys. The host keeps them as the body of its own search item.
- Tests, QUERY.md/CHANGELOG. Send the id to Multitool, ACPAgent, Router and the coordinator. #search-consistency