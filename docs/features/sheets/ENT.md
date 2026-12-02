# ENT: integration and entry points

Status: **reviewed** 2026-12-01 (manual check done for ENT-04). Code read on Pharo 15 (sources `b7a73b3`), 2026-12-01.

How the rest of Pharo reaches the browser, and how the browser reaches the rest of Pharo. Other tools never name Calypso: they ask the tool registry for `#browser` and send it a small opening API. Whatever answers that API is the system browser.

- `ClyFullBrowserMorph class>>registerToolsOn:` registers Calypso as `#browser`; `StMethodBrowser class>>registerToolsOn:` registers the query results as `#messageList` (QRY).
- The `browse` methods of the kernel (`Object`, `Behavior`, `CompiledMethod`, `Package`…) go through `Smalltalk tools browser`.
- Iceberg is the one integration that lives in Calypso's own packages (`Calypso-SystemPlugins-Monticello-Browser`).

## ENT-01: The default system browser (M)

**Behaviour.** `Smalltalk tools browser` answers the browser registered as `#browser`: today `ClyFullBrowserMorph`. The world menu, the shortcuts and every tool that browses code open that one. The Spec browser can be registered instead, by a setting (plan, Phase 5), and then every entry point of ENT-02 opens it.

**How to trigger.** World menu ▸ Browse; `Smalltalk tools browser open`.

**Code.** `ClyFullBrowserMorph class>>registerToolsOn:` (`registry register: self as: #browser`); `Smalltalk tools toolNamed: #browser`.

**Edge cases.** Two browsers registered as `#browser`: the last one wins (`ToolRegistry>>register:as:` is `tools at: aNameSelector put: aClass`), and nothing remembers the one before.

**Existing tests.** None.

**Scenarios.**
- `ENT-01.a` Given the Spec browser registered as `#browser`, when `Smalltalk tools browser open` is sent, then a Spec browser opens.

**Manual check.** None.

**Notes.** The setting that registers it belongs to SET.

## ENT-02: "Browse" from everywhere (M)

**Behaviour.** Any tool that browses code opens the system browser on it, with the right selection: a class (its definition), a method (its class, its group and the method, in its editor), a package, an object (its class). One call also selects a piece of the method's source (highlight).

**How to trigger.** `browse` on a class, a method, a package or any object; Iceberg ▸ Browse on a package or a method; Settings ▸ browse definition.

**Code.** The opening API, on the class side of `ClyFullBrowserMorph`, with the number of senders in the image:
- `open` (World menu), `openOnClass:` (72, `Behavior>>browse`, `Object>>browse`), `openOnClass:selector:` (16, `CompiledMethod>>browse`), `openOnClass:selector:highlight:` (2, `CompiledBlock>>browse`, `StSettingPresenterItem>>browseDefinition`), `openOnPackage:` (6, `Package>>browse`), `openOnMethod:` (2);
- `openOn:`, `openWithState:`, `openOn:withState:` take Calypso objects (a navigation environment, a browser state): only Calypso and its tests send them.

**Edge cases.** A class side method (`openOnClass: C class selector:`); a method of a trait; an extension method (its package is not its class's package); a method that no longer exists (`openOnClass:selector:` with a removed selector); an obsolete class.

**Existing tests.** None checks the opening API itself. Calypso's tests and ours (`ClySpMorphicBrowserDriver>>openOnClass:`) use `openOnClass:` and `openOnPackage:` to set up.

**Scenarios.**
- `ENT-02.a` Given class `C`, when `C browse` is sent, then a browser opens with `C` selected and its definition shown.
- `ENT-02.b` Given method `C>>m`, when `(C>>#m) browse` is sent, then a browser opens with `C`, the group of `m` and `m` selected, and `m` in its editor.
- `ENT-02.c` Given method `C class>>m`, when it is browsed, then the browser is on the class side with `m` selected.
- `ENT-02.d` Given package `P`, when `P browse` is sent, then a browser opens with `P` selected.
- `ENT-02.e` Given method `C>>m` whose source contains `foo`, when `openOnClass: C selector: #m highlight: 'foo'` is sent, then `foo` is selected in the editor.

**Manual check.** None.

**Notes.** These six selectors are the protocol the Spec browser must answer to be registered as `#browser` (ENT-01). The selectors that take Calypso objects are not part of it.

## ENT-03: Senders and implementors from everywhere (exists)

**Behaviour.** Senders, implementors and references from any tool open `StMethodBrowser`, registered as `#messageList`, not the system browser.

**Scenarios.** None: not part of the browser. The browser's own query commands are QRY-01.

## ENT-04: Iceberg integration (M)

**Behaviour.**
- **Commit** (⌘S anywhere in the browser, or Commit in the package menu): with no package selected, opens the Iceberg repositories window; with packages selected, opens the Iceberg commit window of their repository. When several repositories hold them, a dialog asks which; when none, the notification "Selected packages are not managed by Iceberg"; when the repository cannot commit (missing, detached, no metadata), an alert says why.
- **Versions of a method** (in the method menu and as a tab action): opens Iceberg's version history of the method; when no repository holds its package, "No repositories include package …"; several, a dialog asks which.
- **Browse from Iceberg** (Browse repository, Browse package, Browse commit, in Iceberg's windows): opens a browser on the code of that commit, not on the image (BRW-10).

**How to trigger.** ⌘S; the package menu; the method menu or the tab actions; Iceberg's repositories, working copy and history windows.

**Code.**
- `ClyCommitPackageCommand` (`ClyFullBrowserGlobalContext`: ⌘S; `ClyFullBrowserPackageContext`: menu), `executeRefactoring` (`IceTipRepositoriesBrowser ensureIsOpen`, `IceTipCommitBrowser onRepository:`).
- `ClyIcebergShowMethodVersionCommand` (`ClyMethod`: tab action order 1000 and the query group of the menu), `executeRefactoring` (`IceTipVersionHistoryBrowser onRepository:method:`, found by name to avoid a dependency).
- `ClyBrowseIcebergRepositoryCommand`, `ClyBrowseIcebergPackageCommand`, `ClyBrowseIcebergCommitCommand`, declared in Iceberg's windows (`IceTipRepositoriesBrowser class>>calypsoCommandsWith:forRootGroup:` and the two others); each loads the snapshot into an `RGEnvironment` and sends `browseAs:`, which builds a `ClyFullBrowserMorph` directly, not through `#browser`.

**Edge cases.** Packages of two repositories selected; a repository not operational; a method of a package in no repository.

**Existing tests.** None in Calypso. `ClySpTabsTest>>testAMethodInAnIcebergRepositoryOffersItsCommitHistory` (`TAB-07.b`, with `ClySpIcebergRepositoryStub`).

**Scenarios.**
- `ENT-04.a` Given package `P` in no Iceberg repository and selected, when I press ⌘S, then the notification "Selected packages are not managed by Iceberg" is shown and no window opens.
- `ENT-04.b` Given method `m` of a package in no repository, when I run Versions on `m`, then "No repositories include package …" is shown.

The tab action is `TAB-07.b`; browsing a commit is BRW-10.

**Manual check.** ⌘S on a package of a real repository: the Iceberg commit window opens on it. Versions on one of its methods: the version history opens. Checked 2026-12-01: both open.

**Notes.** `RGEnvironment>>browseAs:` names `ClyFullBrowserMorph`: Iceberg's Browse commands will keep opening Calypso even when the Spec browser is the default. To route them, `browseAs:` must ask the registry or the Spec browser must offer the same entry; to decide with BRW-10.

## ENT-05: Hera commands (X)

**Behaviour.** Hera, an external project, adds its own commands to the browser.

**Code.** Not in the image: no Hera package is loaded.

**Scenarios.** None: external, and Hera is not used for now (D-09).
