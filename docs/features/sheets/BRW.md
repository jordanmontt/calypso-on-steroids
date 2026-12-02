# BRW: browser window and shell

Status: **reviewed** 2026-12-02 (manual checks done for BRW-04, 07, 10, 11, 12). Code read on Pharo 15 (sources `b7a73b3`), 2026-12-01.

The window around the panes: how it opens, its title, its layout, closing, spawning a second browser, the toolbar, the scoped view, browsing something other than the image, and the plugins that decorate it. The panes and the tools inside are the other sheets.

- `ClyBrowserMorph` (any Calypso browser) and `ClyFullBrowserMorph` (the four panes).
- `ClyBrowserMorph>>open`: `ensureInitialState`, `openInWindow`, `updateWindowTitle`, minimum extent 650@500; `initialExtent` 915@620 (both scaled by the display factor).
- `ClyBrowserMorph>>layoutChildren`: the panes on the top half, the toolbar and the tabs on the bottom half, with splitters.

## BRW-01: Open a full browser (M)

**Behaviour.** World menu ▸ Browse, or `Smalltalk tools browser open`, opens a browser on the image with nothing selected: the package pane lists the packages (or the projects, SET-01), filtered by the last package filter (PKG-04); the title is "Current image".

**How to trigger.** World menu ▸ Browse; `ClyFullBrowserMorph open` (a `<script>`).

**Code.** `ClyFullBrowserMorph class>>open` (`openOn: ClyNavigationEnvironment currentImage`), `ClyBrowserMorph>>open`, `ClyFullBrowserMorph>>prepareInitialState`; registration as `#browser`: ENT-01.

**Edge cases.** A remembered package filter that matches no package (PKG-04).

**Existing tests.** None for opening itself; every browser test opens one.

**Scenarios.**
- `BRW-01.a` Given the default settings and no package filter, when I open a browser, then the package pane lists the packages, nothing is selected and the title is "Current image".

**Manual check.** None.

## BRW-02: Open on a class, method or package (M)

**Behaviour.** The opening API of ENT-02. Two rules of its own: opening on a class and a selector looks the selector up the hierarchy, so an inherited method opens on the class that defines it; a selector that no longer exists opens the class alone.

**How to trigger.** In DrTests, browse a test that a test class inherits (`ClySpMorphicNavigationHistoryTest` runs the tests of `ClySpNavigationHistoryTest`): `TestCase>>drTestsBrowse` sends the class the test ran in and its selector, and the browser opens on the superclass that defines it.

**Code.** `ClyFullBrowserMorph class>>openOnClass:selector:` (`aClass lookupSelector: aSymbol`, then `openOnMethod:` or `openOnClass:`), `openOnClass:` (`openWithState: [... selectClass: ...]`), `openOnPackage:`, `openOnMethod:`.

**Scenarios.**
- `BRW-02.a` Given class `B` subclass of `A`, `A>>m` and no `B>>m`, when the browser opens on `B` and `#m`, then class `A` and its method `m` are selected, not `B`.
- `BRW-02.b` Given class `C` without `zzNoSuchSelector`, when the browser opens on `C` and that selector, then `C` is selected and no method.

The other openings are `ENT-02.a` to `ENT-02.e`; the tag selected when opening on a class is PKG.

**Manual check.** None.

## BRW-03: The window title follows the selection (M)

**Behaviour.** "Package: P" with a package selected; "Class: C", or "Class: C class" on the class side; "Method: C>>m"; "Project: X" with only a project selected; with nothing selected in the package pane, the name of the environment, "Current image". When the browser shows another environment (BRW-10), " in <its name>" is added.

**Code.** `ClyFullBrowserMorph>>newWindowTitle` (empty package selection: `systemScope description`; otherwise `buildTitleFromSelections`, plus " in …" outside the image), `buildTitleFromSelections`, `ClyBrowserMorph>>updateWindowTitle`.

**Edge cases.** Several items selected (the last one names the title); an inherited method selected (named by its defining class, `printDefiningClass`); the selected package removed (UPD-05).

**Existing tests.** `ClyBrowserToolValidityTest>>testWindowLabelSetAfterPackageCreation`, `testWindowLabelIsUpdatedAfterPackageRemoval`.

**Scenarios.**
- `BRW-03.a` Given package `P` selected, then the title is "Package: P".
- `BRW-03.b` Given class `C` selected, then the title is "Class: C"; on the class side, "Class: C class".
- `BRW-03.c` Given method `C>>m` selected, then the title is "Method: C>>m".

Nothing selected is `BRW-01.a`; a removed package is `UPD-05.a`.

**Manual check.** None.

## BRW-04: Close, and confirm when edits are not saved (M)

**Behaviour.** Closing the window with a tool that has unaccepted edits asks "Changes have not been saved. Is it OK to discard changes?"; No keeps the browser, Yes closes it. Without edits it closes at once. ⌘W closes it too.

**How to trigger.** The close button of the window, or ⌘W.

**Code.** `ClyBrowserMorph>>okToChange` → `ClyNotebookManager>>okToChange` (`tools anySatisfy: #hasUnacceptedEdits`, then `browser confirmDiscardChanges`); `confirmDiscardChanges` (`self application confirm:`).

**Edge cases.** Several dirty tools (one question); a dirty tool kept from another context (TAB-04).

**Existing tests.** None.

**Scenarios.**
- `BRW-04.a` Given a method editor with unaccepted edits, when I close the browser and answer No, then the browser stays open with my edits.
- `BRW-04.b` The same, answering Yes: the browser closes.
- `BRW-04.c` Given no unaccepted edits, when I close the browser, then it closes without asking.

**Manual check.** ⌘W on a browser with a dirty editor: the same question. Checked 2026-12-02.

## BRW-05: Spawn a browser from the current state (M)

**Behaviour.** ⌘B, "Browse" in the menus, or a double click on an item opens a second browser with the same selection (the method, else the class, else the package) and, when the first one is scoped, the same scope. Its history starts with a step that leads back to the first window (HIS-04). The window manager places it, offset from the first.

**How to trigger.** ⌘B in any pane; double click (CMD-05).

**Code.** `ClySpawnFullBrowserCommand` (`ClySystemBrowserContext`: ⌘B and the query group of the menu; `ClyFullBrowserContext`: double click), `ClyBrowserMorph>>spawnFullBrowser`, `spawnBrowser:withState:` (`disablePluginsWhichAreNotIn:`, `wasSpawnedFrom:`), `ClyFullBrowserMorph>>navigateSpawnedFullBrowser:`.

**Edge cases.** Several items selected (the last one); the class side; a variable double clicked (CMD-05.c).

**Existing tests.** `ClySpNavigationHistoryTest` (the history of a spawned browser, HIS-04).

**Scenarios.**
- `BRW-05.a` Given method `C>>m` selected, when I press ⌘B, then a second browser opens with `C>>m` selected.
- `BRW-05.b` Given a browser scoped to package `P`, when I spawn a browser, then it is scoped to `P` too.

**Manual check.** None.

## BRW-06: Window groups (dropped)

Dropped (D-06): see the inventory.

## BRW-07: Resizable panes and tool area (M)

**Behaviour.** The panes take the top half of the window and the toolbar with the tabs the bottom half; splitters between the panes and between the panes and the tools resize them.

**Code.** `ClyBrowserMorph>>layoutChildren`, `addPaneSplitters`.

**Scenarios.** None: the Spec layout is checked by hand.

**Manual check.** Drag the splitter between two panes and the one above the toolbar: both resize. Checked 2026-12-02 between the package and class panes.

**Notes.** Maximizing the tools (TAB) changes the same split.

## BRW-08: Browser plugins (P)

**Behaviour.** Every browser gets the plugins whose class is auto-activated: the critic plugin adds the critiques to the tools (EDT-12), the inheritance analysis plugin enables the abstract and override decorations (DEC-05, DEC-07), and the standard plugin, which `browseAs:` also adds by hand (BRW-10). A spawned browser keeps only the auto-activated plugins of the browser it comes from.

**Code.** `ClyBrowserMorph>>setUpAvailablePlugins` (`ClyBrowserPlugin allSubclasses` that answer `isAutoActivated`), `addPlugin:`, `disablePluginsWhichAreNotIn:`; `ClyCriticBrowserPlugin>>decorateTool:`; `ClyTableDecorator class>>browserPluginClass`, `wantsDecorateTableCellInContext:`; `ClyInheritanceAnalysisBrowserPlugin`, `ClyStandardBrowserPlugin`.

**Scenarios.** Covered by the scenarios of EDT-12, DEC-05 and DEC-07.

**Notes.** Whether the Spec browser keeps plugins as objects or reads the decorators directly is a design question for D2.

## BRW-09: Scoped view (P)

**Behaviour.** "Scoped View" in the toolbar scopes the browser at once to the selected packages: only they stay in the package pane, and the queries of the panes are limited to them. "Set up scope" in the package menu asks for the packages in a dialog first. "Packages" in the toolbar goes back to all packages.

**How to trigger.** Select packages, click Scoped View; or the package menu, Set up scope.

**Code.** `ClySwitchToScopedViewCommand` (toolbar, `ClyPackageToolbarGroup`; `browser packageSelection actualObjects`), `ClySwitchToScopedModeCommand` ("Set up scope", menu of the package context; `prepareFullExecution` opens `StBrowserSearchPresenter`), `ClyFullBrowserMorph>>switchToPackageScopeOf:` (`ClyPackageScope` named "Scoped pckg"), `isScopedModeEnabled`, `defaultNavigationScope`.

**Edge cases.** Scoped View with no package selected (nothing happens); a spawned browser (BRW-05.b); a query in scoped mode (QRY: the empty-result check runs only on the whole image).

**Existing tests.** None.

**Scenarios.**
- `BRW-09.a` Given packages `P1` and `P2` selected, when I click Scoped View, then the package pane lists only `P1` and `P2`.
- `BRW-09.b` Given a scoped browser, when I click Packages, then the package pane lists all packages again.

**Manual check.** None.

**Notes.** The named scopes of the menus (create a scope from the selected packages, Scopes ▸) belong to the NewTools Scopes tool, not to the browser.

## BRW-10: Browse another environment (M)

**Behaviour.** The browser can show code that is not loaded in the image: Iceberg's Browse repository, package and commit (ENT-04) load the code of that commit into a Ring model and open a browser on it. The title adds " in " and the name of the environment (`newWindowTitle`).

**Code.** `RGEnvironment>>browseAs:` (`ClyRing2Environment`, `ClyNavigationEnvironment over:`, `ClyFullBrowserMorph new navigationEnvironment:`, `addPlugin: ClyStandardBrowserPlugin new`), `ClyFullBrowserMorph>>newWindowTitle` (" in …").

**Edge cases.** Commands that change code (the model is not the image); a class of the model that also exists in the image.

**Existing tests.** None.

**Scenarios.**
- `BRW-10.a` Given code that is not loaded in the image (a Ring model with package `P` and class `C`, as Iceberg builds for a commit), when I browse it, then the package pane lists `P` instead of the image's packages, and selecting `C` shows its methods. Expected failure until B-12 is fixed: today the class pane cannot draw.

**Manual check.** In Iceberg, Browse on a repository: a browser opens on its code. Checked 2026-12-02: the title reads "Package: MCP-IDE-Compatibility-Before13 in git@github.com:Evref-BL/MCP.git[main]"; the class pane shows a drawing error instead of the classes (B-12).

**Notes.** B-12: `ClyClassTableDecorator class>>decorateTableCell:of:` builds the hover text of each class from its comment. For a Ring class (`isClassOrTrait` is false) it takes `actualObject comment content` and sends it `ifEmpty:ifNotEmpty:`, but what it gets is an `RGComment`, not a string: "Instance of RGComment did not understand #ifEmpty:ifNotEmpty:". Why `content` answers an `RGComment` here is to find when fixing it.

`browseAs:` builds a `ClyFullBrowserMorph` itself, not through `#browser` (ENT-04): the Spec browser needs the same entry, or `browseAs:` must ask the registry. Which commands should be refused on a Ring model is to decide with the D2 design.

## BRW-11: Keyboard focus between panes (dropped)

**Behaviour.** Declared but never reached: Right and Left arrows were meant to move the focus to the next and previous pane. The table of each pane handles both keys first (it expands and collapses the selected tree item, SEL-02), so the shortcuts never run.

**Code.** `ClySwitchFocusToNextBrowserPaneCommand`, `ClySwitchFocusToPreviousBrowserPaneCommand` (`ClyFullBrowserContext`: `Character arrowRight` and `arrowLeft`), `ClyBrowserMorph>>switchFocusToNextPane`; `ClyQueryViewMorph>>selectionRejected:` (the table's left and right).

**Manual check.** Checked 2026-12-02: Right and Left only expand and collapse trees; the focus stays in the pane.

**Notes.** Dropped (decided with you on 2026-12-02, D-06): nobody can use it today. The walkthrough's K-1 said it worked; it does not.

## BRW-12: The toolbar follows the selection (M)

**Behaviour.** Under the panes, the toolbar (CMD-03) shows the commands of the selection:
- always: All Packages, Scoped View, Projects (radio-like switches);
- a package: also instance side / class side;
- a class: the class view modes (flat, hierarchy), instance side / class side, the method view modes (method groups, variables), and the Class refs. button;
- a method: also the Implementors and Senders buttons.

**Code.** `ClyFullBrowserPackageContext class>>calypsoSystemToolsFullBrowserCommandsIn:` (and the class group and project contexts), `ClyFullBrowserClassContext class>>calypsoSystemToolsFullBrowserCommandsIn:` and `calypsoSystemToolsQueryBrowserCommandsIn:`, `ClyMethod class>>calypsoSystemToolsQueryBrowserCommandsIn:`; `ClyBrowserModeSwitchMorph`; `ClyBrowserMorph>>rebuildToolbar`.

**Existing tests.** `ClyCommandRegistryTest>>testToolbarOfEntriesIsPresentedInGroups` (the groups, not the browser).

**Edge cases.** The toolbar is built from every navigation context of the browser (`ClyToolbarMorph>>updateItems`), the class pane's included, even when no class is selected. The class commands check `isClassSelected` in `canBeExecuted`, except the side switch (`ClySwitchClassMetaLevelCommand` keeps the default): that is why it shows with only a package selected.

**Scenarios.**
- `BRW-12.a` Given class `C` selected, then the toolbar shows the class view modes, the two sides, the method view modes and Class refs., and no Implementors or Senders.
- `BRW-12.b` Given method `C>>m` selected, then the toolbar also shows Implementors and Senders.
- `BRW-12.c` Given only package `P` selected, then the toolbar shows All Packages, Scoped View, Projects and the two sides, and no class view modes, method view modes or Class refs.

**Manual check.** Checked 2026-12-02: a package alone shows All Packages, Scoped View, Projects, Inst. side, Class side; a class adds Flat, Hier., Methods, Vars and Class refs.; a method adds Implementors and Senders.
