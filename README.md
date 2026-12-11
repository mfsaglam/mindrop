# Mindrop

Save a value under a keyword. Search the keyword in Spotlight. See the value. Or, for a
quick memory, save the value alone and find it by its own words.

Spotlight is the product; the app is the place to create, edit and copy what Spotlight shows.

## Layout

```
Mindrop/
├── Mindrop.xcodeproj           project.xcproj — the JSON format, not project.pbxproj
├── MindropCore/                 Swift package shared by the app and the extensions, in layers
│   └── Sources/MindropDomain/        the model and its rules, Foundation only
│       ├── Memory.swift              model, validation, normalisation
│       ├── MemoryCategory.swift      the fixed categories, and the categorizer protocol
│       ├── MemoryLifetime.swift      how long a temporary memory is kept
│       ├── ValueLayout.swift         card/IBAN groups, recovery phrases, Wi-Fi QR payloads
│       ├── ValueDetector.swift       phone numbers, addresses and web addresses in a value
│       ├── MediaInput.swift          what a value gives a film and TV search: a title, a year, an IMDb link
│       ├── SharedTextParser.swift    share sheet input → a value
│       ├── ImageText.swift           lines read from a shared image, picking them into the details
│       └── LibraryOrganization.swift folder, placement and Stack revisions, merged across devices
│   └── Sources/MindropCore/          the library, and the ports the adapters implement
│       ├── MemoryRepository.swift    the single owner of memories; announces every change
│       ├── MemoryChange.swift        what a change was, for everything that follows it
│       ├── SpotlightUpdater.swift    Spotlight following those changes
│       ├── MemoryCategorization.swift  asking the categorizer, one pass at a time
│       ├── LibraryQuery.swift        what the list, a folder, Recently Deleted and the Stack show
│       ├── BackupMerge.swift         merging a backup in, and finding copies older restores left
│       ├── CloudSyncLibrary.swift    the port iCloud sync uses
│       ├── DriveBackupCoordinator.swift  finding, recovering, making and pruning Drive backups
│       ├── DriveBackupPorts.swift    the ports it works through
│       ├── MediaLookup.swift         film and TV lookup, and the catalog and title-correction ports
│       ├── MemoryStore.swift         JSON persistence in the App Group
│       ├── CoordinatedFile.swift     cross-process safe file access
│       ├── MemoryFolders.swift, MemoryStack.swift  folders and the Stack
│       ├── SpotlightIndexing.swift   the Spotlight port
│       ├── SpotlightAttributes.swift the indexing strategy, as plain data
│       ├── SpotlightOptions.swift    what ships, and the Debug experiments
│       ├── SpotlightSynchronizer.swift  recoverable index synchronisation, the launch check
│       └── SpotlightSyncState.swift  what is known about the index between launches, usage
│   └── Sources/MindropSpotlight/     Core Spotlight: the indexer, routing results back, `MemoryRepository.live`
│   └── Sources/MindropCloud/         CloudKit: iCloud sync and backups
│   └── Sources/MindropBackup/        encrypted iCloud Drive backups, and finding them with a metadata query
│   └── Sources/MindropFeatures/      screen models for the detail screen and the library list, without SwiftUI
├── Server/tmdb-proxy/           Cloudflare Worker between the app and TMDB, holding the TMDB token
│   └── Sources/MindropIntents/       NewMemoryIntent, shared by the app and MindropControls
│   └── Sources/MindropSaveUI/        the save form, shared by both extensions
│       ├── ImageLinesSection.swift      an image's lines as pills, also used by the app's editor
│       ├── ImageTextReader.swift        Vision: the text and QR codes in an image
│       ├── MemoryOptionsSection.swift   Sensitive and Keep, also used by the app's editor
│       ├── SaveToMindropView.swift
│       └── SaveToMindropViewController.swift
├── Mindrop/                     app target (iOS 26+)
│   ├── App/                          MindropApp, RootView, session and routing
│   ├── Features/                     MemoryList, MemoryDetail, MemoryEditor, Categories, Settings,
│   │                                 Spotlight (icons, highlighting, experiments), Fold (iPhone Duo)
│   └── Resources/Assets.xcassets     app icon, accent colour
├── MindropShare/                share extension — the share sheet's app row
├── MindropAction/               action extension — the share sheet's action row
├── MindropControls/             widget extension — the New Memory and Scan controls for Control Center
├── MindropWatch/                Apple Watch app (watchOS 9+), embedded in the iPhone app
├── Tools/                       RenderAppIcon.swift
└── Design/                      the earlier Lucide brain icon and its ISC licence
```

Shared code is a local Swift package rather than files in two targets: the app and the
extension cannot drift, and `swift test` runs the whole suite in under a second with no
simulator involved.

## The project file

`Mindrop.xcodeproj/project.xcproj` is Xcode 26's JSON project format, not the old
`project.pbxproj`. It is a fifth the size, readable, and diffs sensibly, which matters here
because the project is maintained by hand. Converted with:

```bash
xcodebuild -project Mindrop.xcodeproj -convert-project "Xcode Project"
```

The folders are synchronized (`"kind": "folder"`), so a new source file in `Mindrop/`,
`MindropShare/` or `MindropAction/` joins its target with no project edit at all.

One consequence to know about: the `xcodeproj` Ruby gem cannot parse this format, so
fastlane's `build_app` has to be pointed at `Mindrop.xcodeproj/project.xcworkspace` rather
than the project, or it fails while listing build configurations.

## Build and run

```bash
xcodebuild -project Mindrop/Mindrop.xcodeproj -scheme Mindrop -destination 'platform=iOS Simulator,name=iPhone 17 Pro Max' build
```

```bash
swift test --package-path Mindrop/MindropCore
```

App Group `group.mfsaglam.Mindrop`; bundle ids `mfsaglam.Mindrop` and `mfsaglam.Mindrop.Share`.
Edit the app icon in [Icon Composer](Mindrop/Resources/mindrop_icon.icon).
With SwiftDraw installed, regenerate the derived mark assets or check them for drift.

```bash
swift Tools/RenderAppIcon.swift
swift Tools/RenderAppIcon.swift --check
```

### Film and TV lookup

**On hold.** `TMDBClient.isEnabled` is `false`, so no build sends a request to TMDB, its
image servers or the proxy, whatever token or proxy URL is set; the rest of this section
describes the feature for when it is turned back on. The code, the `MediaLookup` tests and
the proxy stay in place. Memories already matched keep their stored media details, and show
only artwork already in the disk cache.

For direct TMDB lookup in a Debug build, add `MINDROP_TMDB_READ_TOKEN` with your TMDB API Read Access Token under **Edit Scheme → Run → Arguments → Environment Variables** in a local Xcode scheme. Use a user scheme in the Git-ignored `xcuserdata` directory to keep the token local.

For production, store the licensed TMDB token as a server-side secret. The proxy attaches it as an `Authorization: Bearer` header to requests it sends to TMDB. The proxy is a Cloudflare Worker in [Server/tmdb-proxy](Server/tmdb-proxy/README.md), with its setup, tests and checks. Set `MINDROP_TMDB_PROXY_URL` on the Release build to the proxy’s public HTTPS base URL that serves the TMDB v3 `search/movie`, `search/tv`, `find/{id}`, `movie/{id}`, and `tv/{id}` routes. Forward `append_to_response` and `include_image_language` on detail requests. Movie details append images, credits, and videos. TV details append images and videos, and include creator credits in the detail response. The app retains the overview, genres, credits, and best supported trailer alongside the existing title metadata. A build without a configured provider can still save and display records.

Verify that a unique IMDb match preserves the original URL and that a unique exact title and year, such as `Dune (2021)`, can apply automatically. A distinctive title without a year, such as `Lord of the Rings Two Towers`, should offer the matching title for confirmation. A short title such as `Up` needs a year or a media hint such as `film önerisi`. If the first lookup finds no match, Apple Intelligence can refine the title on supported devices, and any verified result still requires confirmation. An edit made during lookup should survive the old response. Sensitive records are skipped. See the [TMDB license and attribution terms](https://developer.themoviedb.org/docs/faq).

Open **Memory Detail Artwork** in Xcode Canvas to test backdrop, title logo, **Poster fallback**, and delayed or missing images. The film and TV scenarios use real TMDB artwork. [MemoryDetailArtworkPreview.swift](Mindrop/Features/MemoryDetail/MemoryDetailArtworkPreview.swift)

Dismiss an unconfirmed suggestion using the trailing glass cross. The action saves an empty suggestion list for the current record. The same control offers undo for five seconds and restores the original candidates if the record still matches that dismissal. Use the shared control for future suggestion types. In Xcode Canvas, **Dismiss and Undo Suggestion** runs this flow with an in-memory record and a **Reset suggestion** button. [MediaSuggestionPreview.swift](Mindrop/Features/MemoryDetail/MediaSuggestionPreview.swift) · [SuggestionDismissButton.swift](Mindrop/App/SuggestionDismissButton.swift)

A wrong match is taken off with **Not This Title** in the detail screen's Actions menu, after a confirmation. It saves an empty suggestion list, so the memory keeps its value (already the matched title's name, when it was typed as a title) and the lookup does not run again until the value is edited.

**Action First** runs the app’s film and TV detail layout with preview data. Switch off **Trailer available** to verify that the main action opens the TMDB title page. [MediaActionFirstPreview.swift](Mindrop/Features/MemoryDetail/MediaActionFirstPreview.swift)

Downloaded detail artwork uses a disk cache bounded to 128 files and 96 MiB. The folder thumbnail cache keeps up to 200 files and 8 MiB. HTTP freshness directives govern reuse, with a 24-hour default when the server gives no usable deadline. Map snapshots use the in-memory cache. Permanent deletion removes the record and its metadata from the live store. Shared artwork entries expire or are evicted independently.

## Spotlight: what is indexed, and why

Per memory:

| Field | Value | Reason |
|---|---|---|
| `uniqueIdentifier` | the memory's UUID | how a tapped result routes back to the memory |
| `displayName` | the **value**, and the keyword when placement is `.displayedName`; a quick memory's value alone | what Spotlight draws, and the only field it matches against |
| `title` | the same string | fallback for surfaces that read the title |
| `textContent` | the keyword, when placement is `.bodyText` | drawn as a smaller second line |
| `keywords` | the keyword, plus each of its words | not displayed, and not matched on iOS 26 or 27 |
| `thumbnailData` | the category's icon | drawn in place of Mindrop's icon, with Mindrop's as a badge |
| `phoneNumbers`, `supportsPhoneCall` | a phone number in a Contacts or Family & People memory | Spotlight's **Call** button |
| `userCreated`, `lastUsedDate`, `rankingHint` | always true; last opened; how much it is opened | ranking signals |
| `associateAppEntity(_:priority:)` | **not shipped** (Debug switch): a `MemoryEntity`; priority 200–300 in the Stack, 21–101 once used, else 1 | measured on device: no change to the Top Hit, and it broke the icon and the tap (below) |
| `domainIdentifier` | `memory` | lets one call clear everything Mindrop indexed, and lets the launch check find it all |
| `expirationDate` | the memory's expiry, else `.distantFuture` | **without this, indexed items expire about a month after indexing**; a temporary memory leaves Spotlight at its expiry even if the app is never opened |

Not `alternateNames`: iOS 27 draws its first entry as a grey second line, which only repeated
the keyword. Without it, a long value wraps onto two lines and keeps the keyword in view.

### What the device actually does

Three rounds on a physical iPhone (iOS 26), each a reinstall and a reindex:

| Round | Where the keyword was | Keyword search |
|---|---|---|
| 1 | `keywords`, `alternateNames`, `contentDescription` | **fails** |
| 2 | …and `title`, `displayName`, `textContent` | works — but the row showed the keyword three times |
| 3 | …minus `contentDescription` and `textContent`, so `title` but not `displayName` | **fails** |
| 4 | `textContent` only, display name back to the value | **fails** |

That isolates it: **`displayName` is the only field a Spotlight query matches against.**
`keywords`, `alternateNames`, `contentDescription`, `textContent` and even `title` are all
ignored by the matcher, whatever the documentation implies. Retested on iOS 27, on the
simulator and on a physical iPhone, with `.bodyText`: a keyword found with `.displayedName`
is not found at all, and nothing from Mindrop appears. Still true, so the placement is fixed
in code (`SpotlightAttributesFactory.keywordPlacement`), not a Debug experiment.

The practical consequence is that *the keyword must be visible in the result row for keyword
search to work at all*. There is no configuration that both hides the keyword and finds it.
The value leads the line, so it remains the prominent text.

`KeywordPlacement` is the single switch, and the cases are the trade:

- `.displayedName` → `"SuperFast2026! · wifi"` on one line. **Shipped**, and the only case in
  which keyword search works.
- `.bodyText` → big line `"SuperFast2026!"`, small `"wifi"` under it. Nicer, and the keyword
  cannot be found.
- `.hidden` → value only, no keyword search.

Changing any of this means bumping `SpotlightSynchronizer.currentIndexFormatVersion`, which
triggers one full reindex on the next launch.

### What else Spotlight does with an item

Measured on the simulator (iOS 27), where third-party results now appear:

- **Category icons work.** Each result shows its category's icon (`SpotlightIcons`, the
  category's symbol in white on its colour), with Mindrop's icon as a small badge, and the
  long-press card shows it too. An uncategorised memory keeps Mindrop's icon. Changing a
  category reindexes the memory, since the icon is part of the item.
- **The Call button works**, on the right of the row, and in the Top Hit card. Only for a
  memory filed under Contacts or Family & People: the system's phone-number detector also
  reads a social security number such as `987-65-4321` as a phone number. Never for a
  sensitive memory.
- **The Directions button works too**, given coordinates. Finding them means sending the
  address to Apple Maps (`MKGeocodingRequest`), so it is a Debug experiment, not shipped.
- **iOS only drew the Call and Directions buttons, and the "Search in App" link, after the
  simulator was restarted** following the install. Category icons appeared straight away.
- Spotlight matches what was typed literally on some letters: `Kadikoy` does not find
  `Kadıköy` (ı and i are different letters), and the keyboard's curly apostrophe in `mom’s`
  does not find a keyword saved as `mom's`. The editor offers the plain spelling as an alias: see
  [More keywords](#more-keywords-aliases).

### Search in Mindrop, and highlighting what was searched

- **Tapping a result passes what was typed** (`CSSearchQueryString`, documented only for
  continued searches, but there for taps too on iOS 27). The detail screen marks it, in the
  keyword and in the value, the way Notes marks a search (`HighlightedText`).
- **"Search in App"** sits on the Mindrop section's header in Spotlight, because Info.plist sets
  `CoreSpotlightContinuation`. It opens the list with the same search, matches marked.
- In-app search matches **every word, in any order**, against the keyword and the value, so a
  search carried on from Spotlight finds what Spotlight found. A sensitive memory still
  matches on its keyword only.

### Index synchronisation

`SpotlightSynchronizer` records every mutation as pending *before* attempting it and clears
it only once Core Spotlight confirms. On launch:

- metadata format (`currentIndexFormatVersion`) or options changed → one full reindex;
- otherwise → retry what was left pending, then **check the index** (`verify`).

**The launch check** asks Spotlight what it holds for Mindrop (`CSSearchQuery` on the domain,
fetching each item's drawn line) and puts right the difference: a memory missing or out of
date there is indexed again, an item with no memory behind it is removed. This matters
because Spotlight's index is not in a backup but Mindrop's record that everything was indexed
is: after restoring an iPhone, or moving to a new one, that record says all is well over an
empty index. Verified on the simulator by emptying the index (0 of 19 there, 19 put back), by
adding a memory to the file behind the app's back (1 put back), and by removing one (1
removed). If Spotlight cannot be asked, nothing is touched.

**Usage** (`SpotlightUsage`, in the Spotlight state file, per device, not synced): opening a
memory records when and how often, and reindexes it with `lastUsedDate` and a `rankingHint`
(1 use is 20, 3 are 40, 7 are 60, 31 or more are 100). Spotlight documents both as ranking
inputs; how much they move a result is Spotlight's business.

**The app entity** (`MemoryEntity`, in `MindropEntities`, only in the iPhone, iPad and Mac
apps) is off in shipping builds (`SpotlightOptions.associatesEntity`, index format 16), after
the device measurement below. With Debug's switch on, it is attached to every item with a priority (`SpotlightEntity.priority`): the Stack above
everything, then use (by `rankingHint`), then the rest at 1. Joining or leaving the Stack, and
each use, reindexes the memory with its new priority. A tapped result may now come back as
`OpenMemoryIntent` instead of the `CSSearchableItemActionType` activity, and Spotlight's search
in the app as `SearchMindropIntent`; both paths open the same screens. The share extensions
cannot attach the entity (its type is registered through the app's App Intents metadata), so
they index without it and note the memory in the Spotlight state file (`withoutEntity`); the
app attaches it when it next comes to the foreground (`catchUpSpotlight`) or launches. The
entity is not schematized, so it does not change how the row is drawn.

A memory deleted before its indexing succeeded is removed from the index rather than
resurrected. A failed full reindex deliberately does not bump the version, so it runs again
next launch.

### Spotlight Experiments (Debug builds)

Settings → Debug → **Spotlight Experiments**: how many memories Spotlight holds, Check Now,
Reindex Everything, and *Empty Spotlight, as After a Restore* to watch the check put it back;
category icons, Call, Directions and the app entity with its priority; the keys of the last
activity Spotlight handed the app; **Top Hit Observation**, to record whether a searched
keyword was the Top Hit; and the **Spotlight Log** (`SpotlightEventLog`, last 300 entries, in
the App Group so the share extension's indexing shows too): what was indexed, with or without
the entity and at which priority, uses, and how each result opened (app entity or Spotlight
item). Share sends it as text. Each change reindexes everything. The choices live in the App
Group, so the share extension indexes the same way. Release builds always use
`SpotlightOptions.shipping`.

### What was verified, and what was not

Verified on the iPhone 18 Pro Max simulator (iOS 27.0): everything in the app, and since
this round Spotlight too: results, category icons, Call, Directions, the long-press card,
opening a result with what was typed marked, Search in App, and the launch check.

Verified on a physical iPhone (iOS 26): indexing works, the value is found, and the keyword
is found as long as it is part of the drawn name — see the table above.

The simulator used to drop every third-party item (`searchd` logged "Set existence required
and no set exists, skipping donation" while the API reported success). On iOS 27.0 it no
longer does. If it comes back, restart the simulator.

### Device verification checklist

Run these on a real iPhone, which is the authoritative environment:

1. Save `wifi` / `SuperFast2026!`, go Home, swipe down, type `wifi` → the value appears as the
   prominent line. (iOS 17+ often needs **more than three characters** before Core Spotlight
   matches appear, so test `wifi`, not `wif`.)
2. Type `door` for a memory saved as `office door` → still found, via the word tokens.
3. Tap the result → Mindrop opens the right memory's detail screen, with no flash of the list,
   and the typed word marked.
4. Save a long value (an IBAN, a recovery phrase) → it wraps, and the keyword stays in view.
5. Edit the value, search again → the new value shows. Delete it, search again → gone.
6. Repeat in light and dark appearance; the category icons should read in both.
7. Share text from Safari → Mindrop → save with a keyword → search it in Spotlight **without
   opening the app**. Then repeat from the action row, and once more by sharing a page so the
   link arrives as the value.
8. Turn on Sensitive for a memory, search its keyword → the result reads `keyword · 🔒`, with
   no value and no Call button. Tap it → Mindrop opens it and asks for Face ID.
9. With iCloud Sync on and both iPhones signed in to the same account: add a memory on one,
   bring the other to the foreground → it appears there, and in that iPhone's Spotlight. Edit
   it on the second, delete it on the first → Recently Deleted on both.
10. A phone number under Contacts → a Call button on the result (restart the iPhone once if it
    does not appear). Tap **Search in App** on the Mindrop section → the list, searching.
11. Spotlight Experiments → Empty Spotlight → search: nothing. Relaunch Mindrop → found again.
12. **Top Hit.** Put `gate` / `C24` in the Stack, search `gate` → is Mindrop's result the Top
    Hit card? Record it under Top Hit Observation. Then turn App Entity and Priority off, search
    again, record again: the difference is what the entity buys.
13. Two memories with similar keywords, open one five times, search the shared word → the used
    one is above the other. The log shows its priority rising.
14. Save a memory from Safari's share sheet, search it (no entity yet: the log says "app adds
    it"), open Mindrop, go back to Spotlight → the log shows the entity added; does the result
    rank as the others do?
15. Tap a result → the log says which path opened it: the app entity (`OpenMemoryIntent`) or
    the Spotlight item. Either way the right memory opens, with no flash of the list.

**First measurement, physical iPhone, 9 December 2026** (Debug, entity on, index format 15):

- Results came under the Mindrop section, not as the Top Hit, for most searches.
- Once, the Top Hit: the query was `yeni bir cumle`, the whole keyword of a memory whose value
  is `bu keywordlu`. Spotlight also completed the line inline in the search field. Whether the
  entity's priority played a part is not known yet; run 12 with the switch off to tell.
- In the Top Hit card the line was cut **from the front**, `…keywordlu · yeni bir cumle`:
  Spotlight keeps the matched end in view, so with the keyword last the value is what gets
  cut, in the one place it should be read in full.
- The card's icon was a generic picture placeholder with a small badge, not the category icon.
- Tapping a result opened nothing. Cause found in code: Spotlight resolves the entity through
  `MemoryEntityQuery` before running `OpenMemoryIntent`, with the app launched in the
  background and no screen; the query waited for a library that only the screen loads, and
  gave up. It now reads the memories file when no library is loaded, logs every query
  ("Entity query: 1 of 1 found"), and the intent declares `.foreground`. With that build,
  tapping still opened nothing while the entity was on.

**Second measurement, same iPhone, the same day**, the same searches with the entity on and off:

| Query | What it matches | Entity on | Entity off |
|---|---|---|---|
| `Yeni bir` / `Yeni bir cumle` | the start of a keyword | Top Hit | Top Hit |
| `Bu bir deneme` | a whole keyword | Top Hit | Top Hit |
| `keywordlu` | a word inside a value | not Top Hit | not Top Hit |
| `bu keywor` | the start of the drawn line | – | Top Hit, line in full, Open offered inline |

So the priority made no difference to the Top Hit: Spotlight gives it to a result whose
keyword, or drawn line, starts with what was typed. With the entity off the Top Hit card is
framed, shows the category icon and the whole line, and a tap opens the memory; with it on, the
card lost the icon and the frame, cut the line from the front, and a tap opened nothing. Hence
the entity is not shipped. Steps 12–15 stay on the checklist to measure it again on a later iOS.

**The note experiment, removed.** Notes' and Calendar's own Top Hits are richer cards (a
coloured background, the note's body or the event's date); no `CSSearchableItemAttributeSet`
field styles the card. iOS 27 adds a public `notes` schema to App Intents, so a Debug build
attached a `MemoryNoteEntity` declared `@AppEntity(schema: .notes.note)` (the value as the
note's name, the keyword as its content, the Stack as pinned). Measured on the same iPhone on
9 December 2026: the Top Hit card looked exactly as without any entity, framed, with the
category icon and the whole line. The schema does not give a third-party result Notes' card,
so the code was removed (index format 17 clears what it attached). A two-letter query (`bu k`)
gave the Top Hit to Calendar's card; Mindrop took it from `bu keyword` on.

### Limits Apple imposes

- Spotlight renders the row. No control over ordering, font, colour or truncation, and no
  way to highlight text inside it: Core Spotlight takes plain strings only.
- Items become searchable only after the app has been launched at least once.
- Indexing is asynchronous; a new memory may take a few seconds to become findable.
- Matching usually needs more than three typed characters (iOS 17+).
- Indexed titles are visible to anyone who can unlock the phone, which is why the editor says so.

## The share sheet

Two extensions, because iOS splits the share sheet into two rows that are populated
by two different extension points:

| Row | Extension point | Target |
|---|---|---|
| Apps (AirDrop, Messages, Mail, …) | `com.apple.share-services` | `MindropShare` |
| Actions (Copy, Add to Amazon, Ask ChatGPT, …) | `com.apple.ui-services` | `MindropAction` |

They do the same thing and share all their code: `SaveToMindropViewController` and
`SaveToMindropView` live in `MindropSaveUI`, and each target is a one-line subclass.

**Placement is not ours to control.** The app row is Favorites, which the user sets and
orders, followed by Suggestions, which iOS orders by its own relevance model. A freshly
installed extension lands at the end of Suggestions, behind the *More* button, and no API
promotes it. Users pin it through More → Edit → (+). The action row works the same way via
*Edit Actions…*; it is simply shorter in practice, so Mindrop is easier to spot there.

Both extensions accept **text and web URLs**. For a page share the value is the link; for a
text selection it is the text. When a host offers both, selected text wins, then the link,
and the host's own description last — for a page share that description is the page title,
which is rarely what someone wants stored.

Both also accept **one image** — a screenshot, a photo of a sign, a Wi-Fi card. The
extension reads it on the device with Vision (`ImageTextReader`): text lines in reading order,
and QR codes, listed first; a Wi-Fi code becomes its network and password, as with Scan.
Nothing leaves the phone. The lines appear as pills under **From the Image**, below the
details (`ImageLinesSection`, which the editor's Choose Photo uses too):

- Tapping a pill adds its line to the details on a line of its own; tapping it again takes
  it out. Several can be picked (an address over three lines), and anything typed around
  them stays (`ImageText.toggling`).
- A picked pill stays where it is, inverted (dark on light, light on dark, like the Paste
  button) with a tick, so the same tap undoes it. Whether a pill is picked is read from the
  details, so editing them by hand keeps the pills right.
- Pills wrap like words; a long line wraps to two lines inside its pill.
- Moving picked pills *into* the details field was considered and dropped: a text field holds
  only text, so it would need a custom token editor, and the details would stop being the
  plain text that is saved.
- The keyword stays the user's to type, as everywhere else: nothing is picked or guessed.
- The first twelve lines show, then **Show All**; a screenshot can hold dozens.
- The image is decoded already scaled to 3000 px on its longest side and turned upright, so a
  48-megapixel photo stays well inside an extension's memory limit.
- Text and QR codes are read by separate requests, so one failing doesn't lose the other.
  The barcode detector is unavailable on the simulator, where only the text comes through.

The share extension uses Mindrop’s app icon. The iOS action row uses a transparent
QI template generated from the same artwork, which iOS draws using its alpha mask.

## The detail screen's value

Tapping a Spotlight result opens the memory's detail screen, so that is where a value is
laid out to be read (`MemoryValueView`, using `ValueLayout`):

- **Card numbers and IBANs in blocks of four**, when the whole value is one and passes its
  check (Luhn, mod 97). A value with more after the number is shown as typed.
- **Recovery phrases as numbered words**: 12 to 24 lowercase words.
- **A QR code under a Wi-Fi memory**, for showing a guest the screen, made on the device by
  Core Image. If the value names the network ("Network: Home / Password: …", also in
  Turkish), the code joins it; otherwise it carries just the password, which a camera
  offers to copy. With a network name there is also **Copy Password**, which copies the
  password alone; without one the value is the password, and Copy already copies it.

Display only: tapping the value still copies it **exactly as saved**, never the grouped
form. The category chip, the expiry chip and Edit work as before.

**Copy, Share and the value's own action (Open, Directions) sit in a bar at the bottom of the
screen**, in reach however long the value; the rest scrolls above them. A film or TV title
keeps its own layout, with its actions under the title.

## The look: glass cards

The list and the detail screen are built from native components and Liquid Glass.
On iPhone and iPad, dark mode uses **night navy `#101522`** for the list, memory detail,
settings, and the app's sheets. Form rows and the Spotlight preview panel in
**How Mindrop Works** use **blue-grey `#25324A`**. Light mode uses the system background
and row surfaces. The colours are defined in
[`MemoryScreenDarkBackground`](Mindrop/Resources/Assets.xcassets/MemoryScreenDarkBackground.colorset/Contents.json)
and [`MemorySheetDarkRowBackground`](Mindrop/Resources/Assets.xcassets/MemorySheetDarkRowBackground.colorset/Contents.json).

- **The iPhone's first screen has three parts**, under an inline title so that all three
  fit on screen: the Stack, Recently Saved and Folders (`MemoryListView`, `HomeStackStrip`,
  `CompactFolderRow`). The Stack is the widget's first row (`StackWidgetMosaic` with one
  row), drawn in lines with no background like the widget, but only as tall as its text;
  at accessibility sizes each memory takes a whole row, two at most. A tap opens that
  memory and a long press offers Copy and Remove from Stack; the heading opens the Stack
  screen, where the widget is previewed at its real size. An empty Stack shows Choose
  Memories instead. Recently Saved is two mosaic rows of the newest live memories, ordered
  by when they were saved, not edited (`MemoryListModel.recentMemories`, with tests), with
  their copy buttons. Its All opens the whole library: the `.search` route, which iPhone
  had no other use for, titled All Memories and not starting in the search field. A memory
  just saved is outlined there for a moment, as it is in a folder. Folders are one group of
  52 pt rows (icon, name, the newest pictures, count); Recently Deleted is the group's last
  row and New Folder sits in the heading. This replaced a widget preview at its real size,
  which took 40% of the screen, pushed the folders below it and ran its text across the
  grid's lines at large sizes, and 68 pt folder rows with the icon above the name.
- **The list is a mosaic of cards** (`MemoryMosaic`, `MemoryMosaicGrid`), the Home Screen
  widget's language: each card is as wide as its value needs. Up to five characters
  (`C24`, `EU 42`) take a third of an iPhone row in large type, up to sixteen
  (`Q7M4LX`, `305XL black`) half, anything longer or multi-line the whole row. A hidden
  sensitive value takes half whatever its length; a card with artwork at least half. As in
  the widget, a row starts with the next memory and a gap takes the first of the next few
  that fits; a row with room left stretches its cards, except the last. iPad fits more
  thirds a row; the largest text sizes give one card a row. Each card shows its category's
  symbol (none for Other or no category, nor on a third-width card, where the keyword needs
  the room) and the keyword in light cobalt above the value, a sensitive one with the
  crossed-out eye right after it. A link without a title shows its site and the last part
  of its path in words (`LinkLabel`). A copy button in the top right corner copies the
  value without opening the memory, under Copy's rules (a link copies its address), and
  turns into a checkmark for a moment, with a success haptic. It isn't there while
  choosing, on a value still locked or on an expired card; VoiceOver has a Copy action on
  the card instead. A long press offers Copy and Delete (Recover and Delete for an expired
  one): a grid has no swipe actions. Recently Deleted is a glass row under the cards.
- **Category chips above the grid filter it**: All, then each category the shown memories
  are in, with how many the search finds there. They appear once there are two categories:
  a single category's chip would only repeat All. A filter lapses when its folder is down
  to one category, since no chip is left to show or clear it. They replace the filter menu and the old
  section headings; there is no Group by Category setting any more.
- **Search sits at the bottom right**, a toolbar item after a flexible spacer, not centred.
- **Folders are held and dragged into order** on the library's first screen and in the
  split view's sidebar. Holding still shows Rename and Delete Folder in a context menu (it
  was a `Menu`, whose long press left no room for a drag); moving the finger picks the
  folder up. General stays first, Stack and Recently Deleted stay where they are. The
  screen uses `reorderable()` (iOS 27; on iOS 26 folders keep their order and the menu
  still works). The sidebar uses `List`'s `onMove`: in a `List` with rows outside the
  folders' `ForEach`, `reorderContainer` reported every drop as the end.
- **The Stack's memories are held and dragged the same way**, without Edit first. Their
  rows were a `Menu` too; now a context menu holds Move Up, Move Down and Remove from
  Stack, and the `List`'s `onMove` takes the drag. Its preview is clipped to the card,
  or the whole `List` row lifts. Edit (and the Duo's arrows button) still reorders by handle.
- **The Stack's rows are the folder's cards, a row wide** (`MemoryCard` with `spansRow`):
  category symbol, cobalt keyword, a value sized by its length, the expiry and the copy
  button, instead of a grey keyword over a headline and a chevron. Not the mosaic: the
  Stack has one order, and a mosaic filling its gaps would scramble it under a drag. A row
  has room for the category symbol even beside a short value. The context menu starts
  with Copy, as a folder card's does.
- **The Stack screen is where the widget is edited**: a live preview at the chosen size,
  right under it a size picker (Small, Medium, Large; Extra Large on iPad) and the note on
  why that size, then the cards. The picker moves with the preview's height. Cards the
  widget leaves out at that size are faded, and update as the Stack is reordered. Not
  always the last ones: the mosaic fills a gap a long record leaves with a later short one.
  `StackWidgetSize` (in `MindropWidgetData`, with tests) is the one rule for what a size
  shows; the widget extension lays out through it too, so the preview and the widget
  can't disagree. The preview is drawn at the widget's real size on this iPhone and
  centred, as the Home Screen centres it, so it cuts a value where the widget would.
- **The widget sizes its values to the room it has** (`StackWidgetTypeScale`, in
  `MindropWidgetData`, with tests). Each tile is one block, the keyword right above its
  value, centred in the tile. The rows share the height and the value sizes together:
  short values (codes, seats, times) get the largest step they all fit, from 17 to 64
  points, and long ones the room left, at most 34 points, never larger than the short
  ones and at least 55% of them. Every value of a row shares one size, so "B17" and "09:30"
  side by side read evenly. A large widget with two short records draws them at 56 to 64
  points, where they used to be 34. A row whose records have no keyword and no expiry
  draws no keyword line, so its height goes to the values (on the Duo's Stack preview a
  keywordless pair went from 17 and 17 points to 34 and 20). The estimate counts
  characters; a value it misjudges still shrinks to fit (`minimumScaleFactor`).
- **The widget records its own size** (`StackWidgetDisplaySizes`, in `MindropWidgetData`,
  with tests): each time WidgetKit draws it, the gallery's previews included, it writes
  `context.displaySize` for that family to the App Group, and the preview reads it when
  Mindrop becomes active. Sizes vary by iPhone (a large widget is 349.67 × 365 on iPhone 17,
  366.67 × 382 on iPhone Air) and Apple publishes no table for the newer ones. A size not
  drawn yet is estimated from the width of one that was (large and extra large also share a
  height), else from a 6.3-inch iPhone's.
- **The preview has no background**: only the grid's lines, the text and a thin
  light-cobalt frame, as the widget looks on a clear or tinted Home Screen. A line-drawn
  grid among filled folders and cards stands apart without a colour of its own (a
  coloured block looked pasted on), and the frame keeps the size readable. It shares
  `StackWidgetGrid` with the widget; only the widget's `containerBackground` differs.
- **Which size is previewed**: the one picked on the Stack screen (kept in
  `UserDefaults`), otherwise the largest Stack
  widget on the Home Screen (`InstalledStackWidgets`, from WidgetKit's
  `currentConfigurations`, read again when Mindrop comes back), otherwise the suggested
  size: the smallest iPhone size that shows the whole Stack without cutting a value, which
  is estimated from character counts. A lone long value is suggested a larger size than a
  short one. Picking the automatic size forgets the choice.
- **What joins the Stack goes on top** (`MemoryStack.setMembership`): from the editor's Show
  in Stack, Add to Stack, the Stack's picker (in the order chosen) or the Mac panel. The
  widget, the watch and Command-1 show what was just added; it used to land at the end,
  out of their sight. New memories still join only when asked: the Stack stays a short,
  chosen list rather than a copy of the most recent saves. Two devices adding at once get
  the same rank, and the UUID breaks the tie, as before.
- **Tapping a memory in a Stack widget opens that memory.** Each record in the snapshot
  carries its memory's ID (`StackWidgetSnapshot.Record.id`). In the medium, large and
  extra large Home Screen widgets every tile is a link to its own memory
  (`mindrop://memory/<id>`, the Live Activity's link); a widget that shows one memory (the
  small one, or a Lock Screen widget with one record) opens it from anywhere on it, and one
  with several opens the Stack outside the tiles (`StackWidgetSnapshot.widgetURL(for:)`).
  A snapshot written by an older version has no IDs and keeps opening the Stack until
  Mindrop writes it again. The watch's widget still opens the Stack.
- **A temporary memory counts down in its last day.** On the Home Screen widget its
  tile shows the time left opposite the keyword ("5:42:10"); on the Lock Screen, a memory
  shown alone has it on the right of the value; on the watch, beside the keyword. The system draws
  the timer (`Text(timerInterval:countsDown:)`), so it runs without new entries; the
  timeline only adds an entry when a countdown starts (`Record.countdown(at:)`, through
  `ExpiryCountdown`'s 24 hours, in `MindropWidgetData`, with tests). The Stack screen's
  preview counts down too. A memory further from its expiry shows no countdown.
- **Smart Stacks bring it up when something is about to expire.** Every widget entry
  carries a relevance score (`TimelineEntryRelevance`): 0 when nothing it shows counts
  down, 50 while a memory it shows is in its last day, 100 in its last hour, when the
  expiry reminder has fired. So in a Smart Stack on the iPhone, and in the watch's Smart
  Stack, the Mindrop widget can rotate to the top before a gate or a parking spot
  expires. Only memories the widget has room to show count; the timeline adds an entry
  when the last hour starts. The rule is `StackWidgetRelevance`, with tests. The system
  decides whether to rotate; this was not observed on a device.
- **The Lock Screen layouts are a rule in the package.** What the rectangular Lock Screen
  widget draws for each Layout (how many records it reads, their rows, value sizes,
  separators, the countdown beside a memory shown alone) is `LockScreenStackPlan` in
  MindropWidgetData, with tests; the widget only draws the plan. `LockScreenLayout` holds
  the raw values placed widgets store, which the widget's setting shares. Every widget
  reads the snapshot through `StackWidgetSnapshot.stored()`.
- **No value is cut short on the Lock Screen.** A fixed layout keeps each value to one
  line, so a frame with a long value ("Level B2 blue zone 147") falls back to Automatic,
  which gives it a whole row; Single Focus gives it two lines. Every row's values share one
  size, the largest at which each fits its cell, so Side by Side's "C24" and "09:30" match
  and sit on one baseline; a whole-row value is fitted the same way instead of relying on
  `minimumScaleFactor`. With Show Keywords, a keyword of up to eight characters is drawn
  whole and the value shrinks to leave it room; if even the smallest value would not fit,
  the keyword is cut short instead, and a long value's keyword is left out. The sizes are
  estimated from character counts at the widget's usual width (160 points).
- **Show Keywords on the Lock Screen, off by default.** The rectangular widget's Edit
  Widget has a Show Keywords switch beside Layout. Off, it shows values only, as before:
  the room goes to larger values. On, each value has its keyword before it on the same
  line, half its size, light and faded, and cut short first ("gate C24"); values are a
  step smaller to leave the room. Automatic then gives each record a line, three at most;
  the Grid has no room and keeps values only. A memory without a keyword shows its value
  alone. VoiceOver reads the keyword either way. The rule is in `LockScreenStackPlan`
  (`showsKeywords`), with tests; drawn at the widget's real size on the Mac to check it,
  not yet seen on a Lock Screen.
- **Single Focus fills the widget.** A short value alone is drawn as large as its width
  allows, from 20 up to 52 points ("C24" at 52), less when a countdown takes the right of
  it (44) or Show Keywords puts the keyword above it (40, the keyword at 13 points). A
  long value takes two lines at 20. `LockScreenStackPlan`, with tests; drawn on the Mac
  at the widget's size.
- **A widget says how many memories it leaves out.** When the Stack (or a folder) has more
  live memories than a widget shows, a faded "+N" ends it: on the Lock Screen at the end
  of the last row, whose values leave it room; on the Home Screen left of the last
  memory's copy button, whose tile leaves it room too (`StackWidgetTypeScale`'s
  `endReserve`). Single Focus shows one memory by choice and has none. The count is the
  frame's `liveCount` (unexpired records at its date) less what the layout shows
  (`StackWidgetSize.hiddenCount`, `LockScreenStackPlan.hiddenCount`); a folder adds the
  memories past its 16 in the widget file (`FolderWidgetSnapshot.Folder.moreCount`). An
  off-screen memory's expiry adds a timeline entry, so the count drops on time. Sensitive
  memories are left out of the files and are not counted. VoiceOver reads "Not shown: N".
- **The Home Screen widget's New Memory button is quiet**: a bold plus in the keywords'
  colour (light cobalt on the dark widget, cobalt on the light one) in a faint circle of
  it, 26 points, where a solid 30-point disc was the loudest thing on it. The accent's
  dark cobalt on the dark widget was tried first and read as disabled. The first
  row's last tile leaves it room (`cornerReserve`). Columns are parted by space alone;
  only rows keep a line, since vertical lines shifted from row to row into a brick pattern.
- **The Home Screen widget's background is one tone.** White in light mode in every theme,
  and in dark a tone a little darker than the theme's cards (Cobalt `#172033`), where both
  used to run a faint diagonal gradient. iOS lays its own sheen over a widget, so ours only
  added noise; side by side on the Simulator the flat, darker surface made the values
  stand out most. `ThemePalette.widgetLight`/`widgetDark`, contrast-checked by
  `ThemeTests`. The Live Activity shares it; the watch's Smart Stack keeps its own.
- **Copy from the Home Screen widget.** Each memory in the Home Screen widget has a copy
  button in its bottom corner; tapping it puts the value on the clipboard without opening
  Mindrop (`CopyStackMemoryIntent`, in `MindropIntents`, kept out of Shortcuts). The
  intent runs in the widget's extension and reads the value from the widget's own copy of
  the Stack, which never holds a sensitive memory; a memory that has expired or left the
  Stack since copies nothing (`copyableValue(for:at:)`). It leaves a mark
  (`StackWidgetCopyMark`) so the button shows a checkmark for two seconds
  (`displayTimeline(startingAt:capacity:copied:)`, with tests). The widget gallery's
  examples and the Stack screen's preview have no button; Lock Screen and watch widgets
  neither. Copying from the widget does not count as a use for Spotlight ranking. In the
  simulator the copy worked, but the checkmark did not appear: after a tap the system
  built the marked timeline yet kept drawing the old one. To be checked on a device.
- **A folder on the Home Screen.** Edit Widget › Show picks the Stack (the default, so
  widgets placed earlier keep showing it), General or a folder. A folder widget lays out,
  counts down and copies like the Stack's, has no New Memory button (it would add to the
  Stack), and its background opens the folder (`mindrop://folder/<id>`); a lone memory
  opens that memory. An empty folder says so; a deleted one says Folder Not Found. The
  extension cannot read the library, so on every library change Mindrop writes each
  folder's newest memories, at most 16, to `widget-folders.json` in the App Group
  (`WidgetFolders` in MindropCore picks them; `FolderWidgetSnapshot` in
  MindropWidgetData; both with tests). Sensitive memories are never written, as for the
  Stack. The choices in the picker are the folders from that file. Only the Home Screen
  widget has the setting; Lock Screen and watch widgets show the Stack.
- **Stack at a Glance** is the Lock Screen's smallest Stack widget, apart from the
  rectangular one so it has no Layout setting. Inline, above the clock, it shows the first
  memory's value then its keyword ("C24 · gate"), the value's first line only. Circular
  shows the first memory in Stack order whose value is one line of at most five characters,
  large, with its keyword under it; with none that short, the Stack's symbol and count;
  with an empty Stack, a plus that starts a new memory for the Stack. Tapping opens the
  memory shown, or the Stack. The watch's Stack widget offers the same inline and circular
  faces plus the corner (the value, its keyword on the curve); they open the Stack. One
  rule for all of them: `StackWidgetGlance` (`MindropWidgetData`, with tests).
- **The Stack widget's plus starts the editor with Show in Stack on**
  (`NewStackMemoryIntent`, hidden from Shortcuts): asked for from the Stack, the memory
  lands on top of it. The switch shows it and can turn it off; making the memory sensitive
  turns it off. Control Center, the Action button and Siri keep `NewMemoryIntent`, which
  starts with it off.
- **With nothing saved, the first screen is the onboarding** (`SpotlightGuide`), above the
  Folders group, and so is General: sample Spotlight
  searches typed out in glass, each showing its result the way Spotlight draws a memory,
  then three steps (save under a keyword, swipe down on the Home Screen, type the keyword)
  and Save Your First Memory. There is no separate onboarding screen. It also shows when
  every memory was deleted, above the Recently Deleted row. A search or a filter that finds
  nothing still gets the system's empty view.
- **Settings → How Mindrop Works shows the guide again** (`HowMindropWorksView`), for anyone
  who has saved since or never saw it (a first memory from the share sheet, Siri or the
  watch means the list was never empty). No button, and the preview types the user's own
  keywords: up to five memories that Spotlight shows in full (not sensitive, short enough
  for a card), the samples if none qualifies. They are taken once when the page opens, so a
  memory arriving by sync can't change the list under the animation. Below the guide,
  More Ways to Save: the share sheet, Control Center, the Action button, Siri (the quoted
  phrase must match the first one in `AppShortcuts.xcstrings`) and, only with a paired
  watch, Apple Watch. Nothing in the app leads to these otherwise. It never opens by itself.
- **Recently Deleted is the same grid in clear glass**: no category tint, so deleted
  memories read as set aside, with the category's icon still coloured. Each card counts
  down to its deletion for good ("in 29 days"), red in the last three days. Tapping a card
  offers Recover and Delete Now; Delete Now still asks first. **Delete All** (top right,
  only while something is there) deletes every one for good, after one alert. Empty (when its last memory
  is recovered or deleted for good), it shows a deleted memory's three stages: Deleted, 30
  days to recover, gone for good.
- **The detail screen is the value on one glass card** with the category tint. The category
  tile (the same icon as in Spotlight) and the keyword sit above it. Below it: Copy in the
  category's colour, which reads "Copied" for a moment; Share; and the value's own action
  when it has one (`MemoryAction`): Open for a web address, Directions to an address in
  Apple Maps, or Call for a number in Contacts, Family & People or Health.
- **Actions (`…`) beside Edit** holds what a memory needs less often: Move to Folder (once
  there is a folder of the user's own), Keep for a memory kept forever (1 Day, 1 Week,
  1 Month from now), Not This Title for a film or TV match, and Delete, which asks first,
  moves it to Recently Deleted and closes the screen. The rules are in
  `MemoryDetailModel`, with tests.
- **At the end, quietly**: the memory's folder, when it was saved, and when its keyword or
  value last changed, if they have. A matched film or TV title is the screen's heading, not
  a copy button; Copy sits right below it.
- **The value's typeface follows its category** (`ValueStyle`). Monospaced, which tells 0
  from O and l from 1, for Codes & PINs, Banking, Accounts, Wi-Fi, IDs & Documents and
  Vehicles, and always for card numbers and IBANs; the system font for people and places;
  even-width digits for contacts; smaller for links. Health, Home & Devices, Other and
  uncategorised memories decide by the value: one word with a digit in it is a code. Long
  values step down in size.

Tried first, and dropped: the same view as Spotlight's long-press preview, through a Quick
Look preview extension with `QLSupportsSearchableItems`. On a device (iOS 27) Spotlight never
started the extension — not with the default content type, nor with an app-declared one
listed in `QLSupportedContentTypes` — and showed its own card, the row's text with "0 KB".
The extension was registered and its method reachable, so this looks reserved for Apple's
apps (News and Wallet ship such extensions).

## iPhone Duo

Built from Apple's guidance (developer.apple.com/iphone-duo/prepare and the iPhone Duo tech
talks) and checked on the Duo simulator, not yet on a Duo. Its simulator needs a release Xcode 27.1 with the iOS 27.1
runtime: the iOS 27.2 beta runtime lists the Duo as unsupported. On a regular iPhone
everything looks exactly as before; that was checked on the iPhone 18 Pro Max simulator.

- **Already right, nothing changed**:
  - SwiftUI scenes and a launch screen, and no `UIRequiresFullScreen`.
  - The Duo layout follows the window’s horizontal size class without checking the
    device model or using `UIScreen.main`.
  - Standard toolbars, which the system stands up vertically beside the side status bar.
  - Sheets, alerts and menus, which move off the fold by themselves.
- **Portrait only, as before**: the outer display honours it. The inner display ignores it,
  and every layout below follows the space it is given, never the orientation.
- **The library uses the iPad split view** at regular width on the inner display.
  Folders, Stack and Recently Deleted appear in the sidebar. General is selected at
  first, and the memory grid and its details use the right pane. The outer display
  uses the single-column library and keeps the open folder or memory.
- **`Fold` finds where the inner display folds down a view**, through
  `reservedRegions(kind: .division, options: .includeInactive)` (iOS 27.1).
  - It finds the fold even while the display lies flat, so a layout keeps its shape as the
    device folds and only the gap at the fold grows.
  - It is nil on every other iPhone, and on the inner display held upright. There the fold
    runs across a scrolling screen, and Apple says scrolling content needn't avoid it.
- **The memory mosaic (`MemoryMosaicGrid`)** puts rows two by two, one on each page, so a
  card never lies across the fold. Each row is packed for its own page
  (`MemoryMosaic(rowWidths:)`): the trailing page, beside the vertical toolbar, is often
  narrower, and fitting both to it left a wide gap on the leading page. The outer margins
  stay as they are, and the gap at the fold is the hinge's.
- **The folder's buttons sit at the foot of the vertical toolbar** on both displays: Choose
  Memories, Search and the cobalt New Memory, top to bottom, in reach of the thumb. iPad
  keeps them in the top toolbar.
  - Held upright, the inner display's toolbar runs along the bottom at regular width. There
    Search is a field between Choose Memories and New Memory (`.automatic`, not
    `.minimize`): minimised, its magnifier merged with the checkmark into one wide capsule.
- **The sidebar stays 280 points wide** with the folder open beside it, so the leading page
  of the folder is narrow and holds one card a row. A sidebar as wide as the leading page
  was tried and dropped: `NavigationSplitView` then lays the sidebar over the folder and
  dims it, and at the widest it keeps beside the folder (about 418 points) the folder's
  scroll content stays under the sidebar.
- **Recently Deleted's grid (`CardGrid`)** shows as many columns as fit, never fewer than
  two. A card is at least 160 points wide, more with larger text.
  - Across the fold it follows Apple's advice for grids: an even number of columns, the same
    on each page.
  - The outer margins stay as they are, and the gap at the fold is wider. A card never lies
    across the fold.
- **The detail screen and the guide (`FoldSpread`)** stack their content in one
  column when it fits inside a single pane. If a full-width layout crosses a vertical
  fold, they can use two pages with their content kept clear of the hinge.
- **Full-width rows and empty states stay on the leading page** (`onLeadingPage()`): the
  Recently Deleted row, the footnotes and the empty views. Nothing is read or tapped across
  the fold.
- **The pull arc stays centred** over the folder, Stack or Recently Deleted, on the fold
  itself when the sidebar is hidden. It shows only while a finger pulls and holds nothing
  to read or tap; on the leading page it sat off to the side of the screen it belongs to.
- **To ship it**: build with a release Xcode 27.1 or later, because App Store Connect takes
  no beta builds. iPhone Duo screenshots in App Store Connect add a badge to the product page.

To check on the Duo simulator:
- the device closed;
- open, held both ways;
- partly folded, both ways;
- folding while editing, with a sheet open, and with a search typed;
- Split View on each side.

## Interface icons

The app, Apple Watch, widgets, and controls use SF Symbols for interface actions and
categories. A category uses the same symbol in lists, detail tiles, menus, and Spotlight
results. Category colors come from the existing category palette.

Spotlight thumbnails are generated from these symbols. Index format 13 refreshes existing
results on launch. The Mindrop QI mark is generated from the Icon Composer artwork.

## Temporary memories

A hotel room, a parking spot, a guest Wi-Fi password: things worth keeping for a while,
not forever. The editor and the share sheet's save form both have a **Keep** row —
Forever (the default), 1 Day, 1 Week, 1 Month, or Until a Date — shared as
`MemoryOptionsSection` in `MindropSaveUI`.

- **At expiry it leaves Spotlight by itself.** The memory's expiry is the indexed item's
  `expirationDate`, so Spotlight drops it on time even if Mindrop is not opened.
- **In the app it is not deleted straight away.** It moves to an *Expired* section at the
  bottom of the list, saying when it will be deleted for good, and stays there for 7 days
  (`MemoryLifetime.expiredRetention`). Deletion for good happens at launch and on returning
  to the foreground (`MemoryRepository.deleteExpired`).
- **Recover** (a long press in the list, or a button on the detail screen) brings an expired
  memory back for good, not on a new timer, and reindexes it.
- **Before it expires** the row says "Expires tomorrow", and the detail screen's expiry
  chip offers 1 More Day, 1 More Week or Keep Forever. A memory kept forever gets an expiry
  from the detail screen's Actions menu (Keep: 1 Day, 1 Week, 1 Month).
- **A reminder an hour before.** A local notification, "hotel · Expires in 1 hour · Room
  512", with **1 More Day** and **Keep Forever** buttons that change the expiry without
  opening Mindrop; tapping it opens the memory. A sensitive memory's value is never in it,
  only its keyword. On for every temporary memory, off with Settings › Expiry Reminders.
  Permission is asked the first time a temporary memory is saved on the device, not at
  launch. A memory set to expire within the hour gets none.
  - Rules in `ExpiryReminder` (MindropCore): which memories, when, what it shows, and what
    the buttons set. `ExpiryReminderCoordinator` follows the repository and reschedules on
    every change, iCloud's and the watch's too, keeping the 60 soonest (the system holds
    64). The adapter is `UserNotificationReminders` in `MindropNotifications`, behind the
    `ExpiryReminderScheduling` port.
  - It is the notification centre's delegate from launch, and holds a button's response
    until the library is loaded, so a button pressed while Mindrop is not running still
    lands.
  - Verified on the simulator with a delivered reminder: permission on the first 1-day save,
    the banner, 1 More Day (a day added to the expiry) and Keep Forever with Mindrop quit.
    A reminder firing on its own after an hour is covered by tests, not watched.
- **Not a category.** How long something is kept says nothing about what it is: a hotel
  room code is still a code. Changing only the expiry does not move a memory up the list.
- Older files decode as kept forever: `expiresAt` is optional.

Verified on the simulator: the Keep picker, saving with 1 Week (stored expiry exactly a
week later), the timer on rows, the Expired section, and Recover. Spotlight dropping the
item at expiry needs a device, since the simulator's Spotlight drops all third-party items.

## Current location in a value

For "where did I park": **Add Current Location** in the editor's + menu (iPhone) writes
where the user is below the details, the street address over the exact point:

```
B2 blue147
Arayicibasi Sk. 2/1, Kadikoy
40.98763, 29.02694
```

- Location access (While Using) is asked the first time it is tapped, and Core Location runs
  only until a position is found: within 20 m, or the best one after 8 seconds (a minute while
  the permission prompt is up). Denied access gets an alert with Open Settings; no position, a
  "Couldn’t Find Your Location" alert. The + shows progress meanwhile.
- The point is read on the device. The address comes from Apple Maps (reverse geocoding),
  so the point leaves the device for that, at the user's tap only. No address, no line: the
  point alone is written.
- A line that is a latitude and longitude with decimals (`ValueDetector.coordinate`) gets
  **Directions** to that exact spot, on the detail screen and as Spotlight's Directions
  button, before any address in the value. Spotlight gets it as it is, with no lookup, so it
  is on in shipping builds; looking up a typed address stays a Debug experiment. Never for a
  sensitive memory.
- The rules (`CurrentPlace`, `Coordinate`, the detector) are in `MindropDomain`, the screen
  logic in `CurrentPlaceModel` (`MindropFeatures`), Core Location behind the
  `CurrentPlaceLocating` port; `CoreLocationPlaceLocator` is the app's adapter.

Checked on the simulator: the prompt and its text, the address and point written, Directions
in the bottom bar opening Maps. Not checked on a device: precision in a car park and indoors.

## A photo with a memory

The photo of the parking sign is often worth more than the text read from it. A memory can
keep **one photo**:

- The share sheet keeps the shared image; the editor's **Choose Photo** keeps the picked one.
  Both show it in a **Photo** row with a button to remove it before saving
  (`PhotoAttachmentSection`, in `MindropSaveUI`).
- It is shrunk before it is kept (`PhotoEncoding`): at most 1600 px on the longest side, HEIC
  (JPEG where HEIC is unavailable), stepping down to 1200 and 900 px until it is under
  700 KB. A phone photo comes out at a few hundred KB. Its metadata, location included, is
  dropped.
- The memory holds only which photo and its size (`MemoryPhoto`); the bytes are a file in the
  App Group's `Photos` folder, behind the `MemoryPhotoStoring` port. `MemoryPhotos` attaches,
  replaces and removes them, and clears out files no memory names (an hour after they were
  written, so a save in progress in the share extension keeps its file). A memory in Recently
  Deleted keeps its photo until it is deleted for good.
- The detail screen shows it as a link shows its picture: at the top of the value card,
  in the same 16:9 frame (`DetailHero`, shared with `LinkPreviewView`), the value under
  it. The frame crops it, so a corner mark says there is more; tapping it shows all of it
  full screen, pinched or double-tapped to zoom (a double tap zooms in on where it
  landed), then dragged around without going past the photo's edges; an X closes it. A memory whose card already has a picture
  (a link preview, a film) keeps the photo under the card. Hidden with the value while a
  sensitive memory is locked.
- Spotlight shows a small copy as the result's thumbnail instead of the category icon. Never
  for a sensitive memory.
- **iCloud sync:** the bytes travel inside the memory's record, in an encrypted field, so they
  are end-to-end encrypted like the value (a CKAsset would not be). The 700 KB limit keeps the
  record under CloudKit's 1 MB. The photo follows the memory's own merge: the version changed
  last wins. Arriving photos are written before their memory is stored.
- **Drive backups** carry the photos as bytes. From this version the backup file is a binary
  property list (version 3) instead of JSON, which would write every byte as text, a third
  larger. Version 1 and 2 files still open. Restoring writes the backup's photos before its
  memories.
- Not yet: a photo on the Mac (the menu bar panel saves text only), the Apple Watch, the
  widgets and the Live Activity.

Checked on the simulator: Choose Photo, the Photo row, the detail screen and full screen; a
3000 × 2000 photo kept as a 1600 × 1067 HEIC. Not checked: sync between two devices, and the
Spotlight thumbnail on a device.

## Live Activity

One memory on the Lock Screen and in the Dynamic Island, on the iPhone: the value large,
the keyword above it, and for a temporary memory its expiry: in its last day a countdown,
before that the date ("Expires · Dec 18", the year added when it differs), as a timer
years away would read "61319:59:59"; "Expired" once it passes. The same 24-hour rule as
the widgets (`ExpiryCountdown`, in `MindropWidgetData`, with tests); the choice is made
when the activity is drawn, so one shown a little over a day before keeps the date.
Tapping it opens the memory. One at a time: a new one replaces the last.

- **By itself, 8 hours before it expires**: the next temporary memory is scheduled to start
  8 hours before its expiry, even with Mindrop closed (iOS 26's scheduled Live Activities,
  no server), with an alert showing its keyword and value. Only the soonest is scheduled,
  and it is planned again on every change, so an edit, One More Day or a delete moves or
  cancels it. One saved from the share extension or Save to Mindrop is scheduled the next
  time Mindrop opens. If a temporary memory is already in its last 8 hours when Mindrop
  comes forward, the soonest starts then. Each memory only once, so one closed from the
  Lock Screen stays closed. If it starts beside one shown by hand, the older one ends when
  Mindrop next opens.
- **By hand**: the Show as Live Activity switch below Show in Stack on the detail screen,
  for any memory; on while it is showing, switched off to take it off. A toast says
  "Added as a Live Activity" with where to see it, or "Live Activity removed". The switch is
  the only place for it; the Actions menu no longer repeats it.
- **Never a sensitive memory**: the action is not offered, and one made sensitive while on
  show is taken off.
- **It follows the memory**: an edit updates it; deleting, expiring or making it sensitive
  ends it. It ends at the expiry or after the system's 8 hours, whichever is first.
- Rules in `LiveMemory` and `LiveMemoryCoordinator` (MindropCore, tested); ActivityKit in
  `ActivityKitLiveMemory` (`MindropLiveActivity`) behind the `LiveMemoryPresenting` port.
  `MemoryActivityAttributes` in `MindropWidgetData` is shared with the widget extension,
  which draws it (`MindropControls/MemoryLiveActivity.swift`). The app's Info.plist has
  `NSSupportsLiveActivities`.
- Verified on the simulator (iPhone 17): Show on Lock Screen, the compact and expanded
  Dynamic Island, the Lock Screen card, Remove from Lock Screen recognised after a relaunch,
  the automatic start for a memory expiring in 3 hours, counting down, and a scheduled one
  starting on time with Mindrop closed.

## Toasts

After an action, a short message drops from the top of the screen, gone after three seconds
(four for a failure) or a tap. One at a time: a new one replaces the last. `Toast` and
`ToastCenter` in `Mindrop/Features/Toasts/`; `RootView` hosts them with `.toastHost()`, so a
toast raised as a screen closes (delete from the detail screen, a sheet's Save) still shows.

- **Success**, a light green tone and a success haptic: added to the Stack, added as a Live
  Activity, moved to a folder, a new expiry ("Expires tomorrow"), kept forever, recovered,
  previous value restored, folder created or renamed, Recently Deleted emptied.
- **Info**, the theme's own colours and a light tap: removed from the Stack, Live Activity
  removed, moved to Recently Deleted, folder deleted, deleted for good.
- **Failure**, a light red tone and an error haptic: "Couldn’t save. Please try again." It
  replaces the alert of the same words on the library, folder, Stack, detail and Recently
  Deleted screens; sheets (the editor, a new folder, the Stack picker) keep their alert, as
  the sheet covers the toast.
- Opaque, not glass, so the screen below never shows through the words. VoiceOver reads
  each one.

## Sensitive memories

Some values should not be readable by whoever picks up an unlocked iPhone and types a word
into Spotlight: an ID number, a card, a PIN. The editor and the share sheet's save form both
have a **Sensitive** switch (`MemoryOptionsSection` in `MindropSaveUI`). It is off by default and
only the user turns it on or off; nothing turns it on by itself, whatever the category.

- **Spotlight never receives the value.** A sensitive memory is indexed as
  `"atlas ssn · 🔒"`: the keyword stays in `displayName`, the only field Spotlight matches, so
  it is still found, and tapping the result opens Mindrop. Spotlight itself cannot ask for
  Face ID, so leaving the value out is the only way to hide it there.
- **In the app the value is dots until unlocked**, in the list and on the detail screen.
  The card and the editor's switch mark it with an eye with a slash, not a lock, so it is
  never mistaken for the Codes & PINs symbol (a number sign).
  Opening a sensitive memory asks for Face ID (or Touch ID, or the passcode) straight away;
  cancelling leaves a **Show Value** button. Copying is a second tap after unlocking, and the
  Wi-Fi QR code is hidden too. Edit asks first, because the editor shows the value.
- **A copied value stays on this device and leaves the clipboard after 90 seconds**
  (`ClipboardItem`). On iPhone and iPad it is copied local-only, so Universal Clipboard does
  not offer it to the Mac, and with an expiry date. The Mac has no such options: it marks
  the copy with `org.nspasteboard.ConcealedType`, which clipboard managers skip, and clears
  it after 90 seconds unless something else was copied since.
- **One unlock covers every sensitive memory until Mindrop goes to the background**
  (`SensitiveAccess`), the way locked notes stay open while you work with them. Not on
  merely becoming inactive: the Face ID prompt itself does that.
- **In-app search matches a sensitive memory's keyword only**, so typing part of a hidden
  value does not reveal which memory holds it.
- **A sensitive memory needs a keyword**, the one exception to [quick memories](#quick-memories):
  with no keyword, its Spotlight line would be the lock alone. `MemoryNormalizer.validate`
  refuses it (`sensitiveNeedsKeyword`), so turning Sensitive on with the keyword empty asks
  for one, and so does clearing the keyword of a sensitive memory.
- **An iPhone without a passcode shows the value**: there is nothing for iOS to ask for, and
  the phone is open to anyone anyway.
- Changing only the switch is not an edit: the memory keeps its place and its category, and
  is reindexed. Older files decode as not sensitive. Index format version 9 reindexes
  everything once, so existing items pick up the new format.

Verified on the simulator: the switch and its footer, saving, dots and the lock in the list,
the Face ID prompt on opening (with simulated enrolment and a matching face), the value after
unlocking, and dots again after going Home and coming back. The Spotlight line itself needs a
device, since the simulator's Spotlight drops all third-party items.

## iCloud sync and Recently Deleted

Memories stay the same on every device signed in to the same iCloud account. Sync is on by
default and can be turned off in Settings (**iCloud Sync**); turning it off deletes nothing,
here or in iCloud, and turning it back on sends whatever changed in the meantime.

- **CloudKit's private database, through `CKSyncEngine`** (`CloudSync` in `MindropCore`).
  One record per memory, named by its UUID, in a zone called `Memories`, container
  `iCloud.mfsaglam.Mindrop`. The engine does the batching, retries and push subscriptions;
  Mindrop decides what changed and how two versions become one.
- **The local file stays the source of truth.** The app works the same offline. Changes are
  found by comparison, not recorded as they happen: a memory whose `modifiedAt` differs from
  what iCloud last agreed to (`CloudSyncState.known`) is sent. So a memory saved by the share
  extension, which does not sync itself, is sent the next time the app runs.
- **End-to-end encrypted.** Keyword, value and category are CloudKit encrypted fields, with
  keys in the user's iCloud Keychain: Apple cannot read them, whether or not Advanced Data
  Protection is on. Dates and flags are plain. Sensitive memories sync like any other; on
  every device Spotlight shows them only as `keyword · 🔒`. If the iCloud Keychain is reset,
  the zone's data is lost to iCloud and the devices send their memories again.
- **Two versions become one** (`Memory.merged`): the later change wins as a whole, except that
  newer text is never lost to a later change of something else. If one iPhone files a memory
  under a category while another edits its text, the edit is kept, with its own category
  unless the user picked one. `modifiedAt` records any change; `updatedAt`, as before, only
  text edits, and still orders the list.
- **Each device keeps its own Spotlight index.** Changes from iCloud go through the same
  Spotlight synchronisation as local edits (`MemoryRepository.applyRemote`).
- **Folders and Stack.** The same zone holds `LibraryMetadata` records for custom folders,
  folder assignments, and Stack entries. Each contains an encrypted string field named
  `payload`. Folder names, placement, and Stack changes sync independently of memory text.
  Stack membership and rank merge separately, including when removal and reorder happen
  offline. A folder's order travels in its record with its name
  (`MemoryFolders.move`). A move between neighbours with room between them rewrites only
  the moved folder, so a rename or move of another folder on another device survives; when
  there is no room, every folder is renumbered 1024 apart, and later moves fit again.
  Existing folder and Stack files seed this metadata on upgrade. A device with no
  local organization contributes no assignments. The first upgraded launch fetches the zone
  again so it can read metadata an older build may have previously skipped.
- **Pushes.** The remote-notification background mode lets iCloud wake Mindrop when another
  device changes something, so its Spotlight catches up without the app being opened. iOS
  decides when; on returning to the foreground the app also asks for changes.
- **Accounts.** Signing out of iCloud keeps the memories on the device. Signing in, or
  switching accounts, sends them all to the new account. Two iPhones that each had memories
  before syncing keep both sets: nothing is matched by keyword.

**Recently Deleted.** Because a delete now reaches every device, deleting no longer deletes:
it moves the memory to Recently Deleted (`deletedAt`), out of the list and Spotlight, for 30
days. The delete alert still asks first. Recently Deleted is a row at the bottom of the list,
shown only when something is in it; there a memory can be recovered or deleted for good
(**Delete Now**, which asks again). After 30 days it is deleted for good, on every device
(`MemoryRepository.purge`, which also ends expired memories after their 7 days). A memory
deleted for good is a deleted CloudKit record; Recently Deleted itself syncs as a field.

Verified on the simulator: deleting, the Recently Deleted row and screen, Recover, and the
sync engine starting and waiting for an account (the simulator was not signed in to iCloud).
The device build is signed with the iCloud container and push entitlements. Not yet verified:
sync between two real devices. Before an App Store release, the CloudKit schema has to be
deployed from the development environment to production in the CloudKit Console.
For folder and Stack sync, create or verify the `LibraryMetadata` record type and encrypted
`payload` field in development. Before deployment, check that a device with an existing
local folder layout and Stack can transfer them to a second device, including an empty folder.
Check offline moves, a Stack reorder concurrent with a removal, and memory edits from an older
build. These checks require two devices signed into the same iCloud account.

### Shared folders

**On hold since 1.4** (11 December 2026): `SharedFolders.isOffered` is `false`, so Share Folder
is not offered and invitations are not accepted (a toast says the folder couldn't be joined).
A folder already shared keeps Manage Sharing and Leave Folder. Everything below stays as built,
for a later release.

A folder can be shared with other people, for the Wi-Fi, the door code and the main valve
that a household all need. On the iPhone and iPad: hold a folder, **Share Folder**, and the
system screen invites people through Messages, Mail or a link. Later the same menu says
**Manage Sharing**, where people are added or removed and sharing is stopped.

- **Everyone reads and edits.** The people invited open the invitation, the folder appears in
  their Mindrop and their Spotlight, and they can edit, add and delete its memories. Two
  edits of the same memory merge like any synced change (the later one wins, History keeps
  the other). The system screen offers only this: private, read and write.
- **Sensitive memories stay out.** A sensitive memory cannot be moved into a shared folder,
  one cannot be created in it, and a memory in it cannot be made sensitive: the switch is
  off with a line saying why. The menus only offer the folders a memory may move to.
- **A folder someone shares with you** shows people on its folder icon. Its memories don't
  move into or out of it; you create them there. Its menu has only **Leave Folder**: its
  memories go from your devices and Spotlight, and the owner keeps them. The same happens
  when the owner stops sharing it. Deleting a shared folder you own removes it for everyone.
- **How it is stored.** The shared folder is one encrypted `SharedFolder` record in the
  owner's `Memories` zone, the root of a CloudKit share; its memories name it as their
  parent (`CloudSharedFolder`). Moving a memory in or out changes only its parent, so nothing
  moves between zones and every field stays end-to-end encrypted, for the people it is
  shared with as for the owner. `CloudSync` sends the folder records and parents for the
  owner; `SharedFolderSync`, a second `CKSyncEngine` on the shared database, keeps joined
  folders for everyone else, behind the `SharedFolderLibrary` port. It forgets a folder's
  memories before taking them off the device, so leaving never deletes anything from the
  owner, and the owner's own sync never uploads memories of a joined folder.
- The rules (`FolderSharing`, `MemoryFolders.refusal(moving:to:)`) are in the package, with
  tests. Sharing needs iCloud Sync on. The Mac shows and searches joined folders' memories
  but does not start or accept a share yet.

Not verified: everything that needs two Apple Accounts on two devices: inviting, accepting,
editing on both sides, leaving and stopping. The simulator here has no iCloud account; it
shows the menu and the "Couldn’t share the folder" screen. Before release the
`SharedFolder` record type must be deployed to the production CloudKit schema.

### iCloud Drive backups

Settings → iCloud Drive Backups supports manual file backups and enables
automatic backups by default. Mindrop checks for library changes when it opens and after
local edits. It backs up at most once every 24 hours per device and retains the three latest
uploaded files in iCloud Drive → Mindrop → Backups. Settings shows the last confirmed upload.

Drive backups include active memories, custom folders, folder assignments and kept photos (see
*A photo with a memory*). Mindrop
compresses the snapshot, encrypts it with AES-GCM, and stores its key in iCloud Keychain.
On a fresh installation with no local library, Mindrop downloads and restores the latest
Drive backup when the file and its key become available. Restore from File brings back
missing memories by their original IDs and adds copies of earlier versions. Earlier
files can still be restored and contain memories only. Review Duplicate Memories lets
users move selected matching copies from General to Recently Deleted.

If older CloudKit backups exist, Previous iCloud Backups lists them from the private
`MemoryBackups` zone. Users can restore active memories as copies, delete a single
backup, or confirm deletion of all listed backups. The archive link disappears when the
account has no previous backups.

For distribution, ensure the iOS and macOS signing profiles include CloudDocuments and
refresh the app's build version so iCloud Drive picks up its document container metadata.

### Export and import

Settings › **Export and Import** moves memories in and out as plain files, for another app
or a spreadsheet, where a Drive backup is encrypted and opens only in Mindrop.

- **Export as JSON** writes Mindrop's own file: keyword, value, aliases, folder by name, a
  category the user picked, dates, and the photo. **Export as CSV** writes keyword, value,
  aliases, folder, created and expires, for any spreadsheet. Deleted and expired memories
  stay out.
- **Sensitive memories stay out** unless **Include Sensitive Memories** is on, which asks for
  Face ID first and then says the file shows their values to anyone who opens it.
- **Import Files** takes files or a whole folder:
  - Mindrop's JSON or CSV, and any spreadsheet's CSV: columns by name (keyword, title or
    name; value, text, content or note), a semicolon separator and Excel's byte order mark
    are understood; without a header two columns are keyword and value.
  - Google Keep: Google Takeout writes a JSON file a note (unzip the archive in Files first).
    The title is the keyword, a checklist becomes one line an item (☐ ☑), the first label
    the folder; notes in Keep's trash are left out.
  - Obsidian, and any Markdown or text notes: pick the vault. Each note becomes a memory
    under its file name, its first-level folder becomes a Mindrop folder, front matter is
    left out, its `aliases` become the memory's aliases, and a first heading that repeats the
    title is dropped. Hidden folders (`.obsidian`, `.trash`) are skipped.
- **Paste Text** is for Apple Notes and anything else that can be copied: a line
  "keyword: value" (or keyword, tab, value) is a memory under the keyword, any other line a
  quick memory. List bullets are dropped.
- Before anything is saved, a summary says how many memories are new, how many Mindrop
  already has (same keyword and value), how many cannot be saved (empty, expired, or
  sensitive without a keyword) and which folders it creates. A folder of the same name is
  reused. A keyword shorter than four characters becomes the start of the value
  ("pin: 1234"), so nothing is lost. A folder shared with you takes nothing, and a sensitive
  memory does not go into a folder you share: those land in General.
- Everything is added in one write, so Spotlight, iCloud and backups see one change. The
  rules are `LibraryTransfer` and `ImportFiles` (`MindropCore`) and the formats
  `PortableMemory` (`MindropDomain`), with tests; the screen is `ExportImportView`.

## Apple Watch

The watch app saves memories without reaching for the iPhone. The iPhone files the memory,
adds it to Spotlight, gets its category from Apple Intelligence, and sends it to iCloud.
The details come first and the keyword is optional, as in the editor, so a dictated line is
enough for a [quick memory](#quick-memories).

The Stack widget shows the first eligible memory on compatible watch faces and the first two
in the watchOS 10+ Smart Stack. Tapping it opens a read-only Stack on the watch. The iPhone sends
the first six eligible Stack memories through WatchConnectivity. The watch stores their display
text and expiry dates in an App Group shared with the widget, which can advance as records expire.

Each memory leaves the watch two ways, and arriving twice is harmless (one identifier):

- **To the iPhone through WatchConnectivity**, always: a user-info transfer, which the
  system queues and delivers whenever the iPhone is reachable, even with either app
  closed. The iPhone's `WatchLink` takes it in with `applyRemote`, as if it had been synced
  from another device, then asks iCloud sync to send it on.
- **Straight to iCloud**, only while the iPhone says iCloud Sync is on (`WatchLink` keeps
  the watch told, through the application context; until it hears, the watch assumes off).
  `CloudRecordUpload` saves the same encrypted record the iPhone's sync engine writes, so it
  reaches the iPhone even when the iPhone is far away. No account, or an iPhone that has
  never synced, means WatchConnectivity alone.

**watchOS 9 and later**, the oldest Xcode 27 builds for: Series 4 and later, the first SE,
every Ultra. A Series 3 stops at watchOS 8 and cannot run it. Liquid Glass (the Save button)
from watchOS 26, the standard filled button before; `ObservableObject` rather than
`@Observable` (watchOS 10). The iPhone-only parts of `MindropCore` (`MemoryRepository`,
`CloudSync`) are marked watchOS 10, since the watch uses neither.

Until one of them has it, a memory waits on the watch in a small outbox file
(`WatchSender`), and the screen says how many are waiting. The wire format both sides share
is `WatchHandoff`. watchOS has no Core Spotlight, so `MindropCore` builds for watchOS with
the Spotlight indexer and router left out.

Testing: the Mindrop scheme embeds the watch app; the MindropWatch scheme runs it on a
watch simulator paired with the iPhone simulator (`xcrun simctl pair`). In Debug builds,
`-debugSave "keyword=value"` on the watch saves a memory at launch, and
`-debugWatchArrival "keyword=value"` on the iPhone feeds one in as if it had come from the
watch. Verified on the simulators: the watch app runs; the iPhone's iCloud setting reaches
the watch; a memory "from the watch" arriving while the app starts is filed and categorised.
Not verifiable there: on the watchOS 27.2 / iOS 27.2 simulators the transfer left the watch
but the iPhone's WatchConnectivity daemon failed internally and never handed it to the app,
and simulators have no iCloud account. Both need a real iPhone and Apple Watch.

## New Memory from anywhere

One intent, `NewMemoryIntent`, opens Mindrop on a blank editor with the keyboard up in the
value, so each of these is also the way to a [quick memory](#quick-memories). It is offered
in three places:

- **Control Center and the Lock Screen**: the *New Memory* control, from the
  `MindropControls` widget extension. Added through Control Center → + → Add a Control →
  Mindrop. It uses the QI mark as the custom symbol `mindrop.mark`, generated from
  the app icon’s vector layer. Control Center caches a control's
  look, so after changing the symbol it shows the old one until Control Center is edited.
- **The Action button**: an App Shortcut, so Settings → Action Button → Shortcut lists
  Mindrop → New Memory with nothing to build in the Shortcuts app.
- **Siri**: "New memory in Mindrop", "Add a memory to Mindrop", translated in
  `AppShortcuts.xcstrings`.

The intent lives in its own package target, `MindropIntents`, because a control's intent
must be compiled into both the app and the widget extension, and the share extensions,
which link `MindropCore`, must not offer it. It sets `openAppWhenRun`, so it always runs in
the app. All it does is raise `NewMemoryRequest.shared.isPending`; the list watches that
flag and presents the editor. A flag rather than a call, because the intent can run before
the list is on screen on a cold launch.

Verified on the iPhone 18 Pro Max simulator (iOS 27): the control appears in the gallery
under Mindrop, and tapping it opens the editor both from a cold launch and with the app
in the background. The simulator's control gallery only picked the control up after the
simulator was restarted. The Action button needs a device.

## The Mac: menu bar only

On the Mac, Mindrop has no window, no Dock icon and no place in Command-Tab
(`LSUIElement`). It lives in one panel, opened from its menu bar icon or the global
shortcut, Control-Command-M by default. The design and the reasons are in
[DESIGN.md](DESIGN.md#mac-yalnızca-menü-çubuğunda).

- `Mindrop/App/MenuBar/MenuBarController.swift` owns the icon, the panel and the shortcut.
  The panel is a borderless `NSPanel` that takes typing without activating the app, and
  closes when it loses the keyboard or on Escape. It follows its content's height through
  `MenuBarPresentation.contentHeightChanged`, deferred to the next run loop turn: letting
  the hosting view size the window recursed through layout until the stack overflowed.
- `MenuBarPanelView.swift` draws it: the capture card, the details on top and focused as
  the panel opens, the optional keyword under them (Return moves down, Return in the
  keyword or Command-Return saves); the
  options and Spotlight's line once something is typed; the Stack, copied with a click,
  Return on a row chosen with the arrow keys, or Command-1 to 9; the introduction on first
  run; Settings (Command-,) and Quit (Command-Q).
- `MenuBarModel` in `MindropFeatures` holds every rule of it, tested in
  `MenuBarModelTests`: saving, the Stack's selection and copying, a Spotlight result.
- `GlobalShortcut.swift` registers the shortcut with Carbon's `RegisterEventHotKey`, which
  needs no Accessibility permission and works in the sandbox. A shortcut another app holds
  fails to register; the panel and Settings then ask for another one.
- `LaunchAtLogin.swift` wraps `SMAppService.mainApp`. The introduction offers it, on by
  default; Settings has the switch.
- A Spotlight result arrives at `MacServices.application(_:continue:restorationHandler:)`
  and opens the memory in the panel, ready to copy. Services, Shortcuts and Control Center's
  New Memory open the panel with the cursor in the card.

The library views for the Mac (`MacLibraryView` and the Mac branches of the detail, Stack
and Recently Deleted views) are no longer reachable; see CLAUDE.md.

Verified by rendering the panel from the Debug build in `--screenshot-demo` mode, which
keeps its memories in memory: the introduction, the Stack, a memory being written with
its options and Spotlight preview, and a copied row. A signed build could not be made on
the development Mac, so the global shortcut, Settings opening from the panel, Open at
Login and a Spotlight result opening the panel still need checking on a signed build.

## Siri: "What's my gate in Mindrop"

Siri reads a memory aloud, and Shortcuts gets it as text: the Get Memory action
(`ReadMemoryIntent` in `MindropEntities`), offered with no setup as an App Shortcut.

- **Phrases**: "What's my ‹memory› in Mindrop", "Read ‹memory› from Mindrop", and "Get a
  memory from Mindrop", where Siri asks which. Translated in `AppShortcuts.xcstrings`.
- **Names.** `MemoryEntity` is named by the keyword (a quick memory by its first line,
  never by its value) with the aliases as synonyms. The phrases know the named memories:
  `SiriMemoryLookup.named`, live memories with a keyword, the 100 most recently touched.
  The app calls `updateAppShortcutParameters()` after loading and after every change.
  Typed or spoken names resolve through `SiriMemoryLookup.memories(named:)`: a keyword or
  alias first, ignoring case and diacritics, with `kapi` matching `kapı`; then keywords
  that contain it; then the in-app search.
- **What Siri says** is the value, and the action returns it for the next step. Runs in the
  background (`supportedModes` `[.background, .foreground(.dynamic)]`): the app does not
  open.
- **A sensitive memory is never said aloud.** Where the app can come forward, Siri asks
  to open it and Mindrop opens on the memory, to unlock; elsewhere (CarPlay, a HomePod)
  Siri says it is sensitive. The action returns nothing for it.
- **Not tried on a device yet**: how Siri matches the spoken names, CarPlay and the watch.

## Save to Mindrop in Shortcuts

`SaveMemoryIntent` is a Shortcuts action that saves a memory without opening Mindrop:
"Save *Details* as *Keyword*", with **Keep** (Forever, 1 Day, 1 Week, 1 Month) and
**Sensitive** under the arrow. It is for automations (arriving at a hotel, a scanned NFC
tag) and for text handed on from other actions.

- **The keyword is the shortcut's to give, and optional.** Whoever builds the shortcut types
  one or leaves it out; Mindrop never makes one up. Run with nothing filled in, the action
  asks for the details only and saves a [quick memory](#quick-memories). The keyword field
  turns off capitals and autocorrect, as the editor's does.
- The same rules as the editor: a keyword under 4 characters, empty details, or Sensitive
  with no keyword stops the shortcut with the editor's wording ("Use a keyword with at least
  4 characters so Spotlight can find it.").
- On success it says "Saved. Type “bike lock” in Spotlight to find it.", or without a
  keyword "Saved. Type a few of its words in Spotlight to find it."
- No date for Keep: a shortcut can't usefully fix one in advance.
- It lives in the app target, not `MindropIntents`, because it needs the store. It runs in
  the app's process in the background, with its own repository, like the share extension,
  and waits for Spotlight before returning, since the app may be suspended straight after.
  It then posts `SaveMemoryIntent.didSave`, and a running app reloads at once (Siri over
  it, or Shortcuts beside it in Split View), which also categorises the memory and sends
  it to iCloud. Otherwise the app catches up when it next comes to the foreground.
- No App Shortcut or Siri phrase: "Save to Mindrop" sits too close to New Memory's "Add a
  memory to Mindrop" in several languages. Now that the keyword is optional Siri would only
  have to ask for the details, so a phrase could be reconsidered. The action is in the
  Shortcuts library under Mindrop all the same.

How Mindrop Works lists it under **Shortcuts**.

Verified on the iPhone 18 Pro Max simulator: the action is listed under Mindrop, asks for
the keyword and details when they are empty, saves without opening the app (the memory is
in the list afterwards), and a three-letter keyword stops it with the editor's message.
Not yet verified since the keyword became optional: a run that asks for the details only.

## Quick memories

A memory can be saved with its details alone. The keyword is optional everywhere a memory
is made: the editor, the share sheet, the Mac panel, the watch and the Shortcuts action.

- **Nothing fills the keyword in.** It stays empty: not a copy of the value, and not a
  shared word such as "quick". Spotlight matches only `displayName`, which already holds
  the value, so a quick memory is found by the words in its value. A copied value would
  only draw it twice (`"Gate B12 · Gate B12"`), and a shared word would put the same
  noise on every line and could not be told apart from a keyword the user typed.
- **Spotlight draws the value alone**, as with `.hidden`, in every placement
  (`SpotlightAttributesFactory.displayName`). No format version bump was needed: memories
  saved before have keywords, and their lines do not change.
- **An empty keyword is the whole model.** `Memory.keyword` stays a `String`; `hasKeyword`
  tells the two apart. Older app versions decode such a memory from a file or from iCloud
  as it is, but their editor still asks for a keyword before it saves an edit.
- **A keyword that is typed follows the old rule**: at least 4 characters
  (`MemoryNormalizer.isTooShort` while typing, `validate` on save).
- **Not for sensitive memories**: see [Sensitive memories](#sensitive-memories).
- **Where it shows.** Lists, the Stack, widgets and the watch leave the keyword line out.
  The detail screen says "No Keyword", and Edit adds one. A dialog names a quick memory by
  the first line of its value, cut to 40 characters (`Memory.name`). The Spotlight guide
  takes its examples from memories with a keyword only, since it animates typing one.

## Saving a keyword again, and History

`gate`, `room` and `parking` are saved again and again. A second memory under the same
keyword would put two lines in Spotlight, so saving one asks first.

- **Where it asks.** The editor and Save to Mindrop (the share sheet and the action
  extension on iPhone and iPad), through `NewMemorySaving` in `MindropCore` and one shared
  dialog (`replaceKeywordDialog` in `MindropSaveUI`). Siri, Shortcuts, the Apple Watch, the
  Mac panel and the Mac share sheet (which writes to an inbox the app imports) keep both
  without asking, as before: no one is there to answer.
- **What matches.** A memory whose keyword is the same, ignoring case and spacing
  (`Memory.hasKeyword(matching:)`); the most recently touched one if there are several.
  An expired memory matches, one in Recently Deleted does not, and a quick memory never
  does. The same value under the same keyword is not asked about: the memory is just
  brought up to date.
- **Replace** keeps the existing memory, its keyword, folder and Spotlight line, and gives
  it the new value and the new save's expiry. A category the user picked stays; an
  automatic one is worked out again for the new value, as after any edit. It stays sensitive if it was. The
  Stack switch adds it to the Stack. **Keep Both** saves a new memory. Cancel goes back to
  editing.
- **Previous values.** Every change of a memory's value, by Replace or by an edit, puts the old
  value on top of `Memory.previousValues`, newest first, at most 10. Restoring one takes it
  out of the list, so it is never listed twice.
- **Other changes.** A new keyword ("Keyword: gate → my gate", or added or removed for a
  quick memory) and a new expiry ("Expiry: Forever → Dec 18, 2026") are kept in
  `Memory.edits` (`MemoryEdit`), newest first, at most 20. They only say what happened:
  nothing to copy or restore. Folder moves are not kept: a memory moved into a shared
  folder would carry its old folder's name to everyone in it.
- **History on the detail screen.** Both lists as one, newest first
  (`MemoryDetailModel.history(of:)`, with tests): a value row copies or restores, an edit
  row only tells. The newest 3 show, then Show All (n), and Show Less after. Hidden with
  the value while a sensitive memory is locked, and not shown in Recently Deleted.
- **Stored with the memory.** In the memories file and in backups as fields older files
  simply lack; in iCloud as the encrypted `previousValues` and `edits` fields (JSON), end
  to end encrypted like the value, since an old keyword is as private as the keyword.
  Older app versions ignore them. When two devices merge, previous values go with the
  newer text and edits are joined, each once (by id). Never in Spotlight.

## More keywords (aliases)

One memory can answer to several keywords: `gate` and `kapı` for someone who searches in
two languages, or `Kadıköy` and `Kadikoy`.

- **Drawn in the line.** Spotlight matches only `displayName`, so every alias is drawn after
  the keyword: `C24 · gate · kapı`, or `door code · kapı kodu · 🔒` for a sensitive memory.
  They also go to `keywords`, split by word like the keyword. Whether a search by an alias
  reaches Top Hit is not measured yet (the keyword's own start does).
- **Rules** (`MemoryAliases.validate`): at most 3; trimmed and collapsed like a keyword;
  each at least 4 characters; repeats and the keyword itself are dropped, ignoring case. A
  quick memory has none: aliases are saved only with a keyword, and an edit that removes
  the keyword drops them. A new keyword equal to an alias takes its place.
- **The editor** lists them under the keyword field, each with a remove button, and offers
  Add Another Keyword while there is room. A keyword with letters an English keyboard
  cannot type (`ı`, `ö`, `ş`, `ß`, `’`) gets a suggestion, Also Find with "Kadikoy"
  (`MemoryAliases.plainSpelling`), since Spotlight does not match one for the other. Save
  to Mindrop, Siri, Shortcuts, the watch and the Mac panel save no aliases.
- **The detail screen** shows them under the keyword. In-app search matches them, and so
  does saving a keyword again: saving under `kapı` offers to replace the `gate` memory.
  Replace keeps the memory's aliases.
- **Stored with the memory**: in the file and backups as `aliases`, in iCloud as the
  encrypted `aliases` field. Changing them is a text edit (`updatedAt`), so they merge
  with the keyword and value. No index format change: memories saved before have none.

## The editor's layout

The editor and the share sheet's save form have the same sections, the details first:

- **Details**, two lines tall to start, with the keyboard up in it for a new memory. In the
  editor a grey **+** on its right opens a menu with Scan (shown only where the iPhone can
  scan) and Choose Photo, and the system's **Paste** button sits under the field on the
  right. For a new memory, Return (labelled Done) saves: a vertical `TextField` cannot
  submit, so the editor takes a change that only adds one line break as a Return
  (`TypedReturn`) and saves instead. A paste, a scan or a picked image line keeps its line
  breaks; editing a memory keeps Return as a line break.
- **From the Image**, only once there is an image: shared, or chosen with Choose Photo.
- **Keyword (Optional)**, with the footer "Optional. What you’ll type in Spotlight to find
  it; without one, words in the details find it." The 4-character hint replaces it once the
  field is left with a keyword too short; Return in the field saves.
- **Sensitive and Keep** together (`MemoryOptionsSection`): most memories use neither. The
  footer says what Spotlight will show: the line itself ("Shows in Spotlight as “… · …”,
  where anyone using this iPhone may see it.") once both fields hold something, the
  general warning before that, the sensitive explanation while Sensitive is on, and the
  expiry note when Keep is not Forever.

Cancel and Save are the system's ✕ and ✓ (`Button(role: .cancel)` / `.confirm`).

Paste is not in the + menu on purpose: a menu can only hold ordinary buttons, which read
the clipboard themselves and make iOS ask "Allow Paste?" each time. Apple's Paste button
does not ask, but it cannot be restyled or put in a menu. A bar above the keyboard was
tried and dropped: the system button keeps its own filled look there too.

## Scan and Paste

Both fill the details only. The keyword is typed by the user or left empty: it is what they
will search for later, so Mindrop never fills or suggests it. Once the details are filled and
the keyword is still empty, the cursor moves to the keyword, where Save works as it is.

- **Scan** (`ValueScanner`) opens VisionKit's `DataScannerViewController` with Live Text
  highlighting. It outlines text and QR codes, and the one the user taps becomes the
  details. A Wi-Fi QR code (`WIFI:T:WPA;S:…;P:…;;`) is read by
  `WiFiCredentials(qrPayload:)` and saved as "Network: … / Password: …", so the detail
  screen reads it as a network and draws the QR code again. An open network, or any other
  QR code, is saved as its raw text. The first scan asks for camera access
  (`NSCameraUsageDescription`). If access is off, the scanner screen says so and links to
  Settings. DataScanner needs a Neural Engine and a real camera, so the button is hidden
  where it is not supported, the simulator included.
- **Choose Photo** opens the system photo picker, which needs no Photos permission: the app
  only gets the photo picked. The keyboard goes down first, so the photo's lines can be seen,
  and they appear as pills under the details, as in the share sheet.
- **Paste** is SwiftUI's `PasteButton`, under the details field. It reads the clipboard
  without the "Allow Paste?" prompt, and the system disables it while the clipboard holds
  no text. Long-pressing the field and choosing Paste works too, also without a prompt.
- **Scan into Mindrop** (`ScanValueIntent`) opens the editor straight on the scanner. Like
  New Memory it is offered as a control (Control Center and the Lock Screen), an App
  Shortcut for the Action button, and to Siri ("Scan into Mindrop"). It raises the same
  `NewMemoryRequest`, with `scans` set.

Verified on the iPhone 18 Pro Max simulator: Paste fills the details with no prompt and
moves the cursor to an empty keyword; the + menu opens with Scan (forced on for the check,
since it is hidden there). Not yet seen on a device: the
scanner itself, the camera prompt, Wi-Fi QR codes, and the Scan control.

Scan uses `text.viewfinder` in the editor, the scanner's empty state, Control Center,
How Mindrop Works, and Siri and Shortcuts. How Mindrop Works lists Scan only where the
editor offers it, and its Siri line names both phrases.

## Localization

English plus 14 languages: Turkish, German, French, Spanish, Italian, Portuguese (Brazil),
Dutch, Russian, Arabic, Hindi, Japanese, Korean, Simplified and Traditional Chinese.

Three UI String Catalogs, because the extensions cannot reach the app's (plus
`Mindrop/Resources/AppShortcuts.xcstrings` for Siri's phrases and
`Mindrop/Resources/InfoPlist.xcstrings` for the Face ID and camera explanations):

- `Mindrop/Resources/Localizable.xcstrings` — the app.
- `MindropCore/Sources/MindropSaveUI/Localizable.xcstrings` — the save form both
  extensions show. Strings in a package resolve against `Bundle.main`, which inside an
  extension is the extension's own bundle, so that view goes through a `localized(_:)`
  helper that names `Bundle.module`.
- `MindropControls/Localizable.xcstrings` — the control's name and description.

Two traps worth remembering:

- **`navigationTitle(someString)` does not localize.** Only literals become a
  `LocalizedStringKey`; a `String` variable ships the English through. The editor's title
  is typed as `LocalizedStringKey` for exactly this reason, and it was caught only by
  running the app in Arabic.
- A memory's keyword and value are user content and must never be looked up. They reach
  `Text` as `String` variables, which is the verbatim initializer, so they are safe.

"Memory" is rendered as *entry*, *item* or *record* in the translations — the literal translation
means a recollection and reads wrong for a saved keyword/value pair.

The copy uses short, direct sentences and a consistent form of address in each language.
Describe what the user saves as *details* or *content*, rather than a mathematical
*value*. Keep standard platform actions familiar. Explain recovery periods explicitly
(30 days after deletion, 7 days after expiry), and label permanent deletion clearly.
Privacy copy must say what is visible in Spotlight and what stays hidden until unlock.

English has explicit catalog values too. The lookup keys stay stable even when the
visible wording changes; edit the `en` localization instead of renaming keys in Swift.
Keep shared wording identical across the app, save form and Control Center catalogs.
Siri's two alternative phrases belong in a `stringSet` for each language, with
`${applicationName}` preserved in every phrase.

Failure screens use localized recovery guidance instead of raw Swift error descriptions.
The original errors remain in view/session state for debugging.

Arabic flips the layout right to left; the native components handle it, and it was checked
on the simulator. Add a language by adding its code to each catalog and to `knownRegions`
in the project.

The editorial pass covers English and all 14 translations. Native-speaker review is
still separate from this copy and terminology review.

## Categories

Each memory is filed under one of a fixed set of categories (`MemoryCategory`) by the
on-device Apple Intelligence model, through the Foundation Models framework. The list is in
one mosaic newest first, each card with its category's symbol, and chips above it filter by
category. The detail
screen shows the category and lets the user pick another, or hand it back with *Automatic*.
Until anything is categorised the list stays flat, so without Apple Intelligence it looks as
it always did.

- **A colour per category**, from the category palette (Wi-Fi blue, Banking green,
  Health red, …), on the chips, the cards' symbols and the detail screen's tile. The
  names stay in the text colour, so they read well whatever the tint.
- **Media** groups film, series, and book titles. Apple Intelligence can suggest it on-device.
  A confirmed TMDB match also assigns Media automatically and retains manual category choices.
- **Ideas** gathers the user's own thoughts and plans: things to make, try or write, gift and
  business ideas. A lightbulb in amber; the value is set as prose.
- **Fixed, not free-form.** A model naming categories freely produces "Wi-Fi", "WiFi
  Password" and "Network" for the same thing, which defeats a filter and cannot be
  translated. The reply is checked against the raw values.
- **Built from real misses.** Version 1 filed a child's social security number under
  *vehicles* (the child is called Atlas), another under *codes*, blood types and birthdays
  under *other*, a credit card under *codes*, and a coffee machine's descale button pattern
  under *codes*. Version 2 adds *Family & People* and *Home & Devices*, and the prompt says
  outright that a leading name is whose note it is, never what it is, and that being made of
  digits does not make something a code. On a 33-entry set built from those misses: 21/33
  for version 1, 33/33 for version 2. That set shaped the prompt, so expect less on real data.
- **Permissive guardrails.** The default guardrails refuse card numbers, passports,
  allergies and birthdays as "may contain sensitive content" — the very things people keep
  here. `.permissiveContentTransformations` lets them through, but allows only a plain text
  reply, not guided generation, so the model answers with one word and
  `AppleIntelligenceCategorizer.parse` maps it back: a category name, or failing that the
  category whose description the reply quotes (it often says "access" for a door code).
- **Rules before the model.** A bare `http(s)` value is a link and a Luhn-valid card number
  is banking (`MemoryCategory.evident(fromValue:)`); the model is not asked.
- **The general model, not the `.contentTagging` adapter**, which filed lockers, bike locks
  and links under *other*. Asking the model to describe the value before choosing ("think
  first") scored no better, so it was dropped.
- **Versioned.** `AppleIntelligenceCategorizer.version` is stored with each automatic
  category; bumping it redoes every automatic category on the next launch. Manual ones stay.
- **Automatic vs manual.** An automatic category is dropped when the keyword or value is
  edited, and the memory is categorised again. A category the user picked is never
  overwritten. Changing a category does not move the memory up the list; it does reindex
  the memory, since Spotlight shows the category's icon.
- **The app does it, not the extensions.** The share and action extensions are torn down
  too quickly to wait for the model; the app categorises whatever they saved the next time
  it comes to the foreground.
- **Without Apple Intelligence** — an older iPhone, the feature turned off, the model still
  downloading — memories stay uncategorised and no category chips appear, so the app
  looks as it did. Categories can still be set by hand.
- **Speed.** About 16 seconds per memory on the simulator, one at a time in the
  background. Not yet measured on a device.
- **Debug log.** Debug builds add *Apple Intelligence Log* to Settings: every request this launch,
  grouped by memory with a request count, each with its prompt, raw reply, outcome and
  duration, plus *Recategorise All* for trying a prompt change. It lives in memory only and
  is compiled out of Release builds, since it holds keywords and values.

## Privacy

Values are treated as arbitrary text. With iCloud Sync on (the default), memories go to the
user's private iCloud database, keyword, value and category end-to-end encrypted (see *iCloud
sync and Recently Deleted*). Two features reach the network, and never for a sensitive,
deleted or expired memory: film and TV lookup, when it is turned on (it is on hold; see
*Film and TV lookup*), sends a title or IMDb ID, an optional year
and the device language through the developer's Cloudflare proxy to TMDB
(`Server/tmdb-proxy`, which logs no titles), link previews fetch a single-URL value's
page directly, without cookies, and Add Current Location sends the point to Apple Maps for
its street address, only when tapped. A kept photo is shrunk and stripped of its metadata,
location included, before it is stored, and syncs encrypted like the value. The keyword never leaves the device for either. A memory the user marks
as sensitive is kept out of Spotlight and hidden in the app until Face ID or the passcode
(see *Sensitive memories*); its value is stored like any other. Categorisation sends the keyword and the first 200 characters of the value to
the on-device model only; Apple Intelligence's on-device model does not use the network. The camera is used only while the scanner is open; frames are read on the device and nothing but the tapped text is kept. Storage lives in the App Group container with file
protection `completeUnlessOpen`. Nothing logs keywords or values — the Spotlight logger
records counts only. Both editors state plainly that saved values can appear in Spotlight,
where anyone using the iPhone may see them, under the switch that prevents it. Device lock is not a guarantee that Spotlight
metadata stays private.

## Tests

245 Swift Testing cases in `MindropCore/Tests`, covering creation, editing, deletion, keyword
and value validation, quick memories without a keyword, value preservation, file persistence across processes, Spotlight
metadata, index recovery after failures, routing by UUID, missing memories, and share
extension input, categorisation (automatic and manual, stale results, edits), and temporary
memories (lifetimes, expiry, recovery, deletion after 7 days), sensitive memories (what
Spotlight receives, search, the switch, older files), Recently Deleted (deleting, recovering,
30 days, change times), iCloud sync (merging two versions, the CloudKit record, what is
pending, the state file), how a value is laid out
(card numbers, IBANs, recovery phrases, Wi-Fi labels and scanned Wi-Fi QR codes), and Spotlight's extras (the launch
check, usage and ranking, category icons, the Call rule, search words and highlights, a
continued search), kept photos (attaching, replacing, orphans, the CloudKit record, backups as
bytes, shrinking and stripping a camera photo). The repository exposes `indexingTask` so tests await indexing instead of
guessing at timing.

What the unit tests cannot cover, and what therefore needs the checklist above: whether iOS
actually shows the items.

## Themes and app icons

Mindrop's screens and the Home Screen widget draw one of five palettes: **Cobalt**, the
brand's and the default, and four that are a thank-you for Mindrop Supporter (see
[the brief](AppStore/monetization-release-prompt.md)): **Graphite**, **Ocean**, **Plum** and
**Amber**. Every theme is dark, as Mindrop's screens are always dark; the widget follows the
system's appearance, so each theme also has a light widget background.

- **On since 1.3.** `SupporterPerks.isEnabled` is `true` in every build: Settings shows
  Become a Supporter, where a supporter picks both (see "Mindrop Supporter purchase").
  Turned off, everyone sees Cobalt, whatever was chosen, and there is no icon to choose.
- **`MindropTheme`** (package, Foundation only) holds the palettes as sRGB values and
  `ThemeSetting`: the choice, kept in the widget's App Group defaults
  (`group.mfsaglam.Mindrop.widget`, key `theme`) so the widget reads it too, and the rule
  for which theme is drawn. `ThemeTests` check that Cobalt keeps the brand's exact colours
  and that every theme stays readable: white on the accent at least 4.5:1, keywords and
  folder symbols at least 7:1 on every surface, secondary text on cards at least 4.5:1,
  the accent no fainter against the screen than Cobalt's own, and the widget's keywords at
  least 4.5:1 in light and dark.
- **`ThemeStyle`** (`Mindrop/Features/Themes`, shared with the widget extension) turns a
  palette into SwiftUI: `RootView` sets `\.mindropTheme`, and views draw `.themeAccent`,
  `.themeSurface`, `.themeKeyword` and the others, or call `.themeTint()`; a view that needs
  a `Color` asks `theme.color(_:)`.
- **The Home Screen widget** reads the theme with its records and draws the theme's
  gradient, keywords and New Memory button. Mindrop reloads it when the theme changes. The
  Lock Screen widget takes the system's colours and is not themed; neither are the Mac
  panel, the extensions or the Apple Watch, which keep Cobalt from their asset catalogs.
- **App icons.** Five alternate icons on iPhone and iPad: **Ivory** (the brand inverted,
  cobalt on ivory) and **Graphite**, **Ocean**, **Plum** and **Amber**, named and coloured
  after the themes. Each is a `mindrop_icon_<name>.icon` package in `Mindrop/Resources`: the
  primary icon's SVG with other colours in `icon.json`, each with its own dark appearance;
  tinted and clear come from the system. The iOS target lists them in
  `ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES`; the Mac target excludes them. `AppIcon`
  (`MindropTheme`) names them for `setAlternateIconName(_:)`, and `AppIconTests` check that
  every one has its package and is listed in the project. The theme and the icon are chosen
  apart: iOS shows an alert whenever the icon changes, so a theme must not change it.

## Animations

Empty and error screens get short, quiet Lottie animations, made from SVG poses by a
generator in `Design/lottie` (outside git) rather than taken from a library. Lottie
(lottie-ios 4.6, from source, Mindrop's first third-party package) is linked only by the
iPhone/iPad and Mac apps, never by `MindropCore`, the extensions, the watch or widgets.

- **`MindropAnimation`** (`Mindrop/Features/Animation`) plays one of the files in
  `Mindrop/Resources/Animations` once, with the Core Animation engine. Its strokes and fills
  are named `accent` or `neutral` and painted at run time: `accent` is the theme's keyword
  colour (Cobalt `#B9CAFF`), `neutral` the system's dark grey `#8E8E93`, so one file serves
  every theme. With Reduce Motion it shows only the settled last frame.
- **The pilot is the empty Recently Deleted screen**: a card lifts out of the bin and the
  lid settles above it, 2.8 seconds, once. Checked on the iPhone simulator: it plays, its
  last frame matches the design's last pose, and Reduce Motion shows that frame at once.
  Not yet checked: another theme's colour at run time (themes are off), a real device's
  smoothness, the Mac.
- **An empty folder or category** (`MemoryListView`'s `emptyState`): a magnifier looks over
  three empty cards in reading order and settles on the free slot, where a text cursor
  blinks twice; 2.9 seconds, once. It takes the place of the folder symbol in
  `ContentUnavailableView`. Seen on the simulator in an empty folder; an empty category
  shows only when the selected category loses its last memory, since its chip goes with it.
- **A search with no results** (`NoSearchResults`, in the library and in the Stack's
  "Choose Memories" sheet): the magnifier looks left and right, then a question mark shows in
  its lens; 2.2 seconds, once. `ContentUnavailableView.search` takes no other image, so the
  view repeats its title and description as Mindrop's own strings, in every language.
- **Error screens**, each in place of its symbol:
  - *Mindrop can't open your memories* (`CantOpenMemories`, one view for the app, the Mac
    settings window and the menu bar panel, which adds Quit): a cabinet's memories drawer is
    pulled, sticks and stays askew.
  - *Couldn't share the folder* (`FolderSharing`): the folder can't reach the cloud above it.
  - *Camera Access Is Off* (`ValueScanner`): the scanner's viewfinder can't lock on and the
    camera is struck through.
  - *Memory Not Found* (`MemoryDetailView`): a card loses its value and leaves a dashed frame.

  Seen on the simulator: Memory Not Found (a `mindrop://memory/` link to a missing id) and
  Couldn't share the folder (no iCloud account). The simulator offers no scanner, and the
  can't-open screen needs a library file that fails to load, so those two were not seen.
- **The rest:**
  - *Stack is Empty* (`MemoryStackView`): two cards drop into place and the top one stays an
    open, dashed slot. The Mac menu bar panel keeps its small symbol: the panel is compact.
  - *You're a Mindrop Supporter* (`SupportView`): a cursor blinks, opens into a heart, and the
    heart beats once. 56 points, in place of the heart symbol.
  - *Waiting on a backup or a share* (`DriveBackupsView`, `PreviousCloudBackupsView`,
    `FolderSharing` while the share is prepared): cards slide into a box, round and round,
    in place of the spinner; with Reduce Motion one still pose.

  None of these three was seen on the simulator: the Stack there is not empty, the thanks
  needs a purchase, and with no iCloud Drive no backup or share starts.
- **Cost:** the Release app's binary grows by about 4.2 MB (14.7 to 18.8 MB, uncompressed).

## Mindrop Supporter purchase

The purchase behind the themes and icons: one non-consumable,
`mfsaglam.Mindrop.plus`, shared with Family Sharing. Nothing free becomes paid, and
Mindrop never opens the screen by itself.

- **The screen.** Settings › Become a Supporter (Mindrop Supporter once bought) opens
  `SupportView` (`Mindrop/Features/Support`), on iPhone and iPad, while
  `SupporterPerks.isEnabled` is on. A photo of the two of us and how Mindrop began, signed
  "Gamze & Fatih", then the theme and icon choices, then the price on the purchase button
  with "one-time, shared with your family" under it, and Restore Purchase. Before buying,
  the choices are a preview: each says what it gives and "Available to supporters.", every
  choice but Cobalt carries a small lock, and a tap does nothing (taps are
  blocked rather than `disabled`, whose dimming would hide the colours). A supporter sees
  a thank-you card above them, and they work. The photo is the `SupporterPhoto` image in the asset
  catalog, a square crop around the two of us at 396 px (a 132 pt circle at 3x). The icon previews are
  `IconPreview<Name>` images exported from each `.icon` package with Icon Composer's
  `ictool` (`--platform iOS --rendition Default --width 64 --height 64 --scale 3`); export
  again after changing an icon.
- **Help, not Support.** The website's help link in Settings is called Help, so it is not
  confused with supporting Mindrop.

- **`SupportPurchasing`** (port, `MindropCore`): the product and its local price, buy,
  restore, whether this person is a supporter, and a stream of changes made outside a
  purchase (an approved Ask to Buy, a refund, a family member leaving).
- **`StoreKitSupportPurchasing`** (`MindropStore`) implements it with StoreKit 2. A
  purchase counts only once verified, and is then finished; restore is `AppStore.sync()`;
  the status comes from `Transaction.currentEntitlements`, skipping revoked transactions;
  `Transaction.updates` is followed for everything else.
- **`SupportModel`** (`MindropFeatures`) is what the support screen will draw: the
  product, purchase and restore progress, Ask to Buy waiting, a failure flag, the status,
  and choosing a theme or icon, which only a supporter can do while
  `SupporterPerks.isEnabled` is on. `SupportModelTests` cover it against a fake store.
- **Refunds.** The model keeps the last status it saw in standard defaults. When it falls
  from supporter to not, at launch or while running, the chosen theme goes back to Cobalt
  and the widget reloads; the icon stays, since changing it would show a system alert the
  user did not ask for. Someone who never bought is left alone.
- **Wiring.** `MindropApp` owns the model on iOS and starts it with the first screen. The
  Mac app has none of Mindrop Supporter in this release and does not link StoreKit; themes
  come to the Mac panel in a later one.
- **Testing locally.** The Mindrop scheme runs with `AppStore/Mindrop.storekit` ($4.99,
  English and Turkish names). In Xcode, Debug › StoreKit › Manage Transactions refunds,
  approves Ask to Buy and clears purchases. Without Xcode (a simulator launch from the
  command line, say), the store cannot be reached; launching a Debug build with
  `--supporter-demo` makes this person a supporter instead, and launching without it
  afterwards behaves like a refund. `--supporter-offer` shows the screen before buying,
  with a $4.99 price; the App Review screenshot (`AppStore/in-app-purchase.md`) is taken
  with it.

## Icon

The iPhone, iPad, Mac, and Apple Watch apps share
[`mindrop_icon.icon`](Mindrop/Resources/mindrop_icon.icon). Its cobalt background
(`#3456D1`) and ivory magnifier and cursor (`#FCFAF5`) use the proportions of the
selected mark in [the design guide](DESIGN.md#ortak-marka-dili). The foreground is
one vector layer. Xcode applies the platform mask and generates the icon assets.

| Appearance | Background | QI mark |
| --- | --- | --- |
| Default | Cobalt `#3456D1` | Ivory `#FCFAF5` |
| Dark | Night navy `#101522` | Light cobalt `#B9CAFF` |

The dark icon values are stored in Display P3 in [`icon.json`](Mindrop/Resources/mindrop_icon.icon/icon.json).
The app’s screen colors are sRGB assets.

The iOS share tile and macOS share menu display the containing app’s icon. The
Control Center symbol, Mac menu bar template, transparent iOS action icon, fallback
app icons, and website brand image are generated by `Tools/RenderAppIcon.swift`
from [the same SVG artwork](Mindrop/Resources/mindrop_icon.icon/Assets/01-search-mark.svg).
The system templates use their platform’s monochrome rendering. The original
Lucide brain is archived in `Design/lucide-brain.svg` with its ISC notice.


## Product website

The English GitHub Pages website lives in `docs/`, with a Spotlight search demo,
Privacy Policy, Terms of Use, and Support. See [AppStore/website.md](AppStore/website.md)
for App Store URLs, publishing, local preview, and maintenance.
