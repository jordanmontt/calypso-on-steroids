# QRY: query results

Status: **reviewed** 2026-12-01 (QRY-02 checked in Calypso; its manual check is redone in the Spec browser). Code read on Pharo 15 (sources `b7a73b3`), 2026-12-01.

Where the results of a query go: senders, implementors, references, and the searches of the editor. In Pharo 15 they open **`StMethodBrowser`** (NewTools, already Spec), registered as the tool `#messageList`. Calypso's own query browser, `ClyQueryBrowserMorph`, is still in the image, but nothing in the UI opens it any more (QRY-03). Decision D-08: port nothing, send every query to `StMethodBrowser`.

- `StMethodBrowser class>>registerToolsOn:` registers it as `#messageList`; `ClyFullBrowserMorph class>>registerToolsOn:` registers Calypso only as `#browser`.
- Calypso's commands ask `Smalltalk tools toolNamed: #messageList` and send it the `StMethodBrowser` API (`browseSendersOfAll:`, `browse:`).
- One older path, `ClyBrowserMorph>>spawnQueryBrowserOn:withState:`, still treats that tool as a Calypso browser and crashes (QRY-02, B-02).

## QRY-01: Queries open `StMethodBrowser` (exists)

**Behaviour.** Senders, Implementors, class and variable references, trait and pool users, local implementors, and a double click on a method group (CMD-05) open a `StMethodBrowser` window on the result: one tab per result, a scope drop-down, a toolbar, columns Location / Selector / Package. The window is not part of Calypso; the Spec browser opens it the same way.

**How to trigger.** The commands of the method pane (⌘N, ⌘M), of the class pane (Class refs.), of the variable mode, of the editor (Senders / Implementors of the word under the cursor, Code search ▸ method source containing it).

**Code.** Each command's `executeRefactoring` sends to `Smalltalk tools toolNamed: #messageList`:
- `ClyShowMessageSenderCommand` (`browseSendersOfAll:`), `ClyShowMessageImplementorCommand`, `ClyShowLocalImplementorsCommand`;
- `ClyShowClassRefCommand`, `ClyShowVariableRefCommand`, `ClyShowVariableWriterCommand`, `ClyShowTraitUsersCommand`, `ClyShowPoolUsersCommand`;
- `ClyShowGroupsInMethodBrowserCommand` (`browse: methodGroups first methods`);
- `ClyBrowserMorph>>browseSendersOf:`, `browseUppercasedReferencesTo:inNameRespolver:`; `ClyTextEditor>>implementorsOf:`, `referencesTo:`, `methodSourceContainingIt`.

**Existing tests.** `StMethodBrowserTest` (24 tests, in NewTools) tests the window itself; `ClyShowPoolUsersCommandTest` tests one command. None checks that a command of the browser opens the window.

**Scenarios.**
- `QRY-01.a` Given method `x` sent by method `y`, when I run Senders on `x` in the method pane, then a `StMethodBrowser` opens listing `y`.

The other commands are the same call with another selector; C3 covers them with the CMD scenarios.

**Manual check.** None: seen in the walkthrough (§9).

## QRY-02: Code search for classes (M, to fix)

**Behaviour.** In a method editor, with a word selected, Code search ▸ "class names containing it" lists the classes whose name contains the word, and "class comments containing it" the classes whose comment contains it. Today both open a debugger, "`StMethodBrowser class` did not understand `#on:systemScope:`" (B-02). Calypso is not fixed (2026-12-02): the Spec browser shows the classes instead. Where it shows them is not decided yet: `StMethodBrowser` lists only methods (see Notes).

**How to trigger.** Select a word in a method editor, right click, Code search ▸ "class names containing it" or "class comments containing it".

**Code.**
- `ClyTextEditor>>classNamesContainingIt` and `classCommentsContainingIt` build a `ClyAllClassesQuery` filtered by the selected text and send `spawnQueryBrowserOn:` to the browser.
- `ClyBrowserMorph>>spawnQueryBrowserOn:withState:` sends `spawnBrowser: (Smalltalk tools toolNamed: #messageList)`, and `spawnBrowser:withState:` sends `on:systemScope:` to it: that is the crash. Before that, a query with no result in the whole image only signals "There are no …".
- The same method is also sent by the Scopes tool (`ScopesPresenter>>referencesToSelectedClass`, `ScopeAbstractPresenter>>showReferencesToClass:`, NewTools), which crashes the same way. Two other callers are no longer reachable from the UI: `ClyBrowserMorph>>confirmEmptySystemQuery:` (its only sender, `confirmUnusedVariablesInDefiningClass:`, has no sender left; removing a variable goes through the refactoring engine) and `browseImplementorsOf:inNameResolver:` (sent only by tests).

**Edge cases.** No class matches (a notification, no window); an empty selection (`lineSelectAndEmptyCheck:` selects the line first); the class side and traits in the result.

**Existing tests.** None for the searches. `NavigationInteractionTest>>testBrowseMethodViaImplementorActuallyBrowseTheClass` reaches the crash through another caller, but it is skipped.

**Scenarios.** Both run on the Spec browser; to complete once we decide where the classes are shown.
- `QRY-02.a` Given classes `CosFooBar` and `CosFooBaz`, when I select `CosFoo` in a method editor and run Code search ▸ "class names containing it", then both classes are shown and no debugger opens.
- `QRY-02.b` Given a class whose comment contains `zzMarker`, when I select `zzMarker` in a method editor and run Code search ▸ "class comments containing it", then that class is shown and no debugger opens.

**Manual check.** Both searches in the Spec browser. In Calypso, confirmed by you on 2026-12-01: "class names containing it" opens the debugger.

**Notes.** The old `spawnQueryBrowserOn:` is not part of the Spec browser, and Calypso's editor is not fixed. The Scopes tool's two callers are fixed upstream in E1, with their own test in the Pharo pull request. Where the class results go is the open question for the Spec browser: `StMethodBrowser` cannot list classes. Options to weigh then: the Spec browser's own class filter (FLT), the Spotter, or a small class-result window.

## QRY-03: Calypso's own query browser (decision D-08)

**Behaviour.** `ClyQueryBrowserMorph`: the result list on the left (class with hierarchy indentation, selector, package, protocol), an editor on the right, a scope drop-down, Flat/Hier., "Run all (n)", every occurrence of the searched text highlighted. It still works when opened from code (`ClyQueryBrowserMorph browseSendersOf: #x`).

**How to trigger.** Only from code. Nothing in the UI opens it.

**Code.**
- `ClyQueryBrowserMorph class>>openOn:`, `browseSendersOf:`, `browseImplementorsOf:inNameResolver:`.
- `ClyOldMessageBrowserAdapter` (the old `#messageList` API mapped to Calypso queries): no reference to it in the image, and it is not registered as a tool.
- `ClyQueryBrowserMorph class>>browseBreakpoints` and `browseBreakpointsIncludingHaltsForTesting`: no sender in the image.

**Existing tests.** `ClyQueryBrowserStateTest`.

**Scenarios.** None: not ported (D-08).

**Manual check.** None.

**Notes.** The code reading confirms D-08: no user path leads to this browser, so retiring it loses nothing. Two of its features are missing from `StMethodBrowser` and could be proposed upstream later: "Run all (n)" on the tests of the result, and Flat/Hier. (`StMethodBrowserTest>>testMethodsAreSortedByHierarchy` suggests the hierarchy sort exists; to check before proposing anything).
