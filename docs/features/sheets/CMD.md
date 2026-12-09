# CMD: commands and interactions

Status: **reviewed** 2026-12-01 (manual checks done for CMD-01, 02, 05, 09). Code read on Pharo 15 (sources `b7a73b3`), 2026-12-01.

How the user reaches what the browser can do: context menus, shortcuts, the toolbar, table icons, clicks, drag and drop and tab actions. What each command does belongs to its area (a class command in CLS, a method command in MTH); this sheet keeps the rules that decide where a command shows and which one runs. The 397 declared entries are listed in the [command catalogue](../command-catalogue.md), and the parity check C3 compares them, one by one, with what a browser shows.

- A command is a subclass of `ClyCommand` (a Commander2 command, `CmCommand`) run in a tool context (`ClyToolContext`): it says what it does (`execute`), its label, icon and tooltip (the first paragraph of its class comment), and whether it can run (`canBeExecuted`). It does not say where it is shown.
- Where it is shown is declared by anchors: class-side methods marked `<calypsoCommands>` add it to the interactions of a `ClyCommandMap` (`contextMenu`, `shortcuts`, `toolbar`, `tableIcons`, `tabActions`, `click`, `doubleClick`, `dragAndDrop`, the text left bar; `tabs` and `tableDecorators` declare tools and decorators the same way). An anchor is a context class (the commands apply to its contexts) or an item type (`ClyMethod`, `Package`…: they apply to the contexts whose selection holds such items).
- `ClyCommandRegistry default` finds the anchors, builds their maps lazily, and answers the entries of an interaction for a context (`activationsOf:inContext:`), sorted by priority. It is reset when a declaration method or a command class changes.
- Each UI asks the registry and renders the answer: `ClyQueryViewMorph>>menuColumn:row:` (pane menus), `ClyTextEditor class>>contextMenuOn:` (editor menu), `ClyKMDispatcher>>dispatch:` (keys), `ClyToolbarMorph>>updateItems`, `ClyBrowserToolMorph>>addNotebookPageOn:` (tab actions), `ClyCommandBasedTableDecorator` (table icons), `ClyQueryViewMorph>>triggerDoubleClickCommands`, `createDragPassengerFor:` (drag and drop). Menus, the toolbar and tab actions go through `ClyCommandGroupBuilder` (a tree of `ClyPresentedGroup` and `ClyPresentedCommand`), drawn in Morphic by `ClyCommandGroupMenuRenderer`.
- The class comment of `ClyCommand` records a spike (November 2026) that gave a Spec list of methods the Calypso menu and shortcuts: what it built and the problems it found are the starting point of the Spec work (notes of CMD-01, 02 and 08).

## CMD-01: Context menus (M)

**Behaviour.**
- Right-clicking an item of a pane, or in an editor, shows the commands declared for the context menu of the selection that can run there; a command that cannot run is not shown.
- Commands are grouped by menu group: a group is either inlined between two lines or shown as a sub-menu (Refactorings ▸, Extras ▸, Debug Points ▸…); a group with no command to show is not shown at all. Inside a group, entries are sorted by order, then by label.
- An item shows the keys of the command's shortcut in this context, chords included (⌘H,⌘J); a sub-menu shows the keys of the shortcut that opens it (⌘T next to Refactorings ▸).
- Some commands give one item per alternative (the scope switcher, `menuAlternatives`) or an item with its own sub-menu (`menuSubmenuFor:`).
- The editor menu is built inside Rubric's code menu (`<RubSmalltalkCodeMenu>`); the pane menus by the pane itself.

**How to trigger.** Right click a row of a pane, or in an editor.

**Code.** `ClyQueryViewMorph>>menuColumn:row:`, `ClyTextEditor class>>contextMenuOn:`; `ClyCommandGroupBuilder>>buildMenuOf:context:pureRoots:` (groups, order, then name); `ClyCommandGroupMenuRenderer>>renderGroup:on:` (inlined or sub-menu, inactive groups skipped), `renderItem:on:` (shortcut tip, icon, tooltip, alternatives, sub-menus), `keyTextOfGroup:`; `ClyCommandInteraction>>hidesCommandsThatCannotRun`.

**Edge cases.** Several items selected (commands that need one item disappear); an item of another package (extension); the class side; read-only code.

**Existing tests.** `ClyCommandGroupBuilderTest`, `ClyCommandRegistryTest` (as model tests).

**Scenarios.**
- `CMD-01.a` Given a method selected, when I open its context menu, then it shows "Senders" with the keys ⌘N.
- `CMD-01.b` Given a method selected, when I open its context menu, then the Refactorings sub-menu holds "Pull up" and shows the keys ⌘T.
- `CMD-01.c` Given a class that is not a test selected, when I open its context menu, then it has no "Run tests".
- `CMD-01.d` Given a class with methods selected and no method selected, when I right click the empty area below the last method, then no menu opens (B-04: a debugger opened; since the fix, Calypso opens a menu).
- `CMD-01.e` Given a class selected and no method group selected, when I right click the empty area below the last group, then no menu opens (B-04: the same).

The complete menu of each context is compared by C3.

**Manual check.** Right click a method: lines split the commands into groups, the sub-menus (Debug Points, Refactorings, Extra) open on hover, and items and sub-menus show their keys. Checked 2026-12-01, on a test method: Debug Points and Refactorings both show ⌘t (B-10, CMD-02); hovering Debug Points shows a tooltip written for developers ("Defines how the debugging point menu group should activate inside the calypso method view."), the class comment of its menu group.

**Notes.** The spike found that a Spec menu merges a group nested in another group, so the lines between groups are lost unless each run of commands is its own Spec group; and that Spec sub-menus do not show the keys that open them.

## CMD-02: Shortcuts (M)

**Behaviour.**
- A key typed in a pane or an editor runs the first command, among those declared for the shortcuts of the context, whose keys match and which can run there. Shortcuts run even when no menu shows them.
- Several commands can share a key (⌘T, ⌘R, ⌘F, ⌘E,⌘M…): the order decides. Entries are sorted by priority, the highest first; with the same priority (all of them today, 0 by default) they keep the order of their anchors (by name), then of the declaration methods of each anchor (by selector), then of the declarations in each method.
- A key that begins a chord waits for the next one (⌘H then ⌘J); a key that is a whole shortcut runs at once, even when it also begins a longer one.
- Keys that no Calypso command takes go to the morph's own key bindings.

**How to trigger.** Select an item, type the keys.

**Code.** `ClyKMDispatcher>>dispatch:` (attached to each tool morph), `ClyShortcutCommandEntry>>tryExecuteCommandInContext:byEvents:` (`matches:`, `matchesCompletely:`, `KMBuffer`); `ClyCommandRegistry>>activationsOf:inContext:` and `sortBlockOf:`; `ClyCommandEntry>>priority`; `ClyCommandMap>>collectDeclarations` (methods by selector).

**Edge cases.** A key whose first command cannot run in this context (the next one runs); the editor's own keys (⌘S, ⌘D "do it"…) against Calypso's.

**Existing tests.** `ClyCommandRegistryTest` (the order of activations).

**Scenarios.**
- `CMD-02.a` Given a method selected, when I type ⌘N, then its senders are shown.
- `CMD-02.b` Given method `m` of class A, and test class ATest with `testM`, when I select `m` and type ⌘H then ⌘J, then `ATest>>testM` is shown (`ClyJumpToTestMethodCommand`, which creates the test method when it is missing). Today ⌘H runs Hierarchical implementors at once (bug B-11, waiting for the maintainers).
- `CMD-02.c` Given a class selected, when I type ⌘T, then the class refactorings menu opens.
- `CMD-02.d` Given a method selected, when I type ⌘H, then its hierarchical implementors are shown (with `CMD-02.b`, it pins that both keys work).

**Manual check.** Real key presses (T-09): ⌘N and ⌘H,⌘J on a method, ⌘T on a class. Checked 2026-12-01: ⌘N and ⌘T work; ⌘H,⌘J cannot be typed, ⌘H opens the hierarchical implementors as soon as it is pressed (B-11).

**Notes.**
- K-4: shared keys are little known; making them discoverable is for later.
- B-11 (⌘H,⌘J unreachable): ⌘H alone is the shortcut of Hierarchical implementors (`ClyShowMethodInheritanceCommand`), declared in a method that sorts before the SUnit one, and a whole shortcut runs at once (third rule above), so the chord never gets its second key, although the menu shows it. The keys are discussed with the maintainers, with those of B-10 ([upstream.md](../../upstream.md)).
- B-10 (⌘T on a covered method opens the Debug Points menu): the four ⌘T entries of `ClyMethod` all have priority 0, and the declaration method of the debug points plugin (`calypsoSystemPluginsDebugPointsBrowserCommandsIn:`) sorts before the SUnit one, so its menu comes first. That explains what you saw on `organisation:`, but not that ⌘T runs the test on a test method: the test of `MTH-04.b` will show it.
- The spike found that Spec dispatches keys differently: it waits as soon as the typed keys begin a longer bound sequence, which broke ⌘M (⌘M,⌘C is declared for classes) and ⌘T (⌘T,⌘O for methods); and Spec lists have their own ⌘T (show the context menu), which wins over Calypso's.

## CMD-03: Toolbar (M)

**Behaviour.** The toolbar under the panes shows the toolbar commands of every navigation context of the browser (packages, classes, groups, methods), group by group with a separator between groups, each group sorted by order then by name. A command can draw its own widget: the mode switches are radio buttons (`ClySwitchBrowserModeCommand`). It is rebuilt when the selection changes. The buttons themselves are BRW-12.

**Code.** `ClyToolbarMorph>>updateItems`, `ClyCommandGroupBuilder>>buildToolbarOf:contexts:`, `ClyCommandGroupMenuRenderer>>renderToolbarOf:on:`, `renderToolbarItem:on:` (`toolbarItemFor:`, else a `ClyBrowserButtonMorph`).

**Scenarios.** Covered by BRW-12 and C3.

**Notes.** Not tried by the spike: still Morphic.

## CMD-04: Table icons (P)

**Behaviour.** Commands declared as table icons show a button in the row of each item they can run on: run tests (DEC-02), run class scripts (MTH-05), the critique actions (DEC-12). Unlike other interactions, they are applied by ascending priority.

**Code.** `ClyCommandBasedTableDecorator` (`ClyCommandRegistry>>activatorsOf:inContext:`), `ClyCommand>>decorateTableCell:using:`; `ClyCommandRegistry>>sortBlockOf:`.

**Scenarios.** Covered by `DEC-02.a`, `DEC-02.b`, `MTH-05.a`.

## CMD-05: Clicks and double clicks (P)

**Behaviour.** A double click runs the first double-click command that can run on the item: on a class, Browse (spawns a browser, CLS-11); on a protocol, Show in method browser; on a live variable (a class variable, or an instance variable of the class side), Inspect value. Any other item, an instance variable included, falls back to Browse: a new browser opens on the selected class. No command is declared for a single click. In editors, a click in the left bar opens its menu (debug points), a double click adds a breakpoint (EDT).

**Code.** Declarations: `ClySpawnFullBrowserCommand` on `ClyFullBrowserContext` (priority 0), `ClyShowGroupsInMethodBrowserCommand` on method groups and `SycInspectVariableValueCommand` on variables (priority 10000; it runs only when `isLive`). `ClyQueryViewMorph>>triggerDoubleClickCommands` and `triggerClickCommands` (`ClyCommandRegistry>>executeFirstCommandOf:inContext:`); `ClyMouseInteractionHandler>>handleEvent:from:` (left bar); catalogue `doubleClick`, `textLeftBarClick`, `textLeftBarDoubleClick`.

**Existing tests.** None.

**Scenarios.**
- `CMD-05.a` Given a protocol, when I double-click it, then a method browser opens with its methods.
- `CMD-05.b` Given a class variable in "Vars" mode, when I double-click it, then an inspector opens on its value.
- `CMD-05.c` Given an instance variable in "Vars" mode, when I double-click it, then a new browser opens on its class.

The class double click is `CLS-11`.

**Manual check.** The double clicks themselves (T-09). Checked 2026-12-01: a protocol opens the method browser; an instance variable (`StFileBrowserBookmark>>icon`) opens a new browser on the class; a class variable opens an inspector.

## CMD-06: Drag and drop (P)

**Behaviour.** Dragging items carries the drop commands declared for them; a row accepts the drop when one of those commands is declared for its kind of item and can run there, and the first such command runs. Hovering a collapsed row during a drag expands it after a delay (PKG-07). The ten drops: classes on a package, tag or "Uncategorized" (PKG-07); methods on a class, a package, a protocol, an extension group or "instance side" (MTH-07, PKG-08, MGP-08); protocols on a class or a package (MGP-09, PKG-08).

**Code.** `ClyQueryViewMorph>>createDragPassengerFor:`, `wantsDropPassenger:at:`; `ClyDragPassenger` (`canBeDroppedInContext:`, `dropInContext:`); `ClyDropCommandEntry` (`dropAnchor`); `ClyCommand>>dropContext`.

**Scenarios.** Covered by `PKG-07.a`, `PKG-08.a`, `MGP-08.a`, `MGP-08.b`, `MGP-09.a`, `MTH-07.a`.

**Notes.** Not tried by the spike: still Morphic.

## CMD-07: Tab actions (P)

**Behaviour.** TAB-07.

**Scenarios.** Covered by `TAB-07.a` and `TAB-07.b`.

## CMD-08: Open a sub-menu from a key or a tab action (P)

**Behaviour.** A shortcut or a tab action can open one sub-menu of the context menu on its own, as a pop-up: ⌘T opens Refactorings on a class, and the source code menu in an editor (on a method, ⌘T is shared with the run-tests commands and Debug Points: MTH-04, B-10); the red "!" tab action of a class opens its refactorings (TAB-07). The pop-up holds the same commands as the sub-menu, and nothing opens when it would be empty. The sub-menu in the context menu shows the keys that open it.

**Code.** `ClyCommandInteraction>>addMenuOf:key:`; `ClyOpenMenuGroupCommand>>execute` (`prepareToOpenIn:`, `createMenu`, `invokeModal`); `ClyCommandRegistry>>shortcutsOpeningGroup:inContext:`.

**Scenarios.** `CMD-02.c`, `CMD-01.b`.

**Notes.** The pop-up is a modal Morphic menu opened on the tool: the spike lists it as needing a Spec version.

## CMD-09: Refactoring preview and failures (M)

**Behaviour.**
- Some refactorings show a preview of their changes before applying them (generate or abstract all accessors, generate lazy accessors, realize class, migrate class references): OK applies the selected changes, Cancel applies nothing; with no change, an alert says so.
- When a command fails: a refactoring error is shown as a message and nothing changes; a refactoring warning asks for confirmation and goes on when the user agrees; a command aborted on purpose says nothing; any other error is not caught (a debugger opens).

**Code.** `ClyCommand>>execute` (`prepareFullExecution`, `isComplexRefactoring`, `executeComplexRefactoring` with `SycRefactoringPreviewPresenter`, `processCommandFailure:`); `ClyToolContext>>processFailure:of:`; `notifyUserOfCommand:` in `Exception`, `RBRefactoringError` (`InformativeNotification`), `RBRefactoringWarning` (`ConfirmationRequest`), `CmCommandAborted`.

**Existing tests.** None in the browser.

**Scenarios.** None: the browser does not test the refactorings, and the preview is a modal dialog, checked by hand.

**Manual check.** On a class with instance variables, "Generate accessors" from the group menu: the preview opens; Cancel changes nothing; OK adds the accessors. Checked 2026-12-01.

**Notes.** The other refactorings, rename included, check their changes and talk to the user through their own drivers, in the refactoring engine, which is the intended design: renaming a method to an existing selector shows the rename driver's dialog ("There are potential breaking changes!", checked 2026-12-01). The failure rules above describe today's browser; no command is known that still reaches them, so the Spec browser does not need its own failure handling for refactorings.

## CMD-10: Commands declared by other packages (M)

**Behaviour.** Any package can add commands to any anchor with its own `<calypsoCommands>` method; they appear at once, without restarting the browser. A package can also hide a command declared by another one (`remove:`, `removeMenuOf:`) or give it other keys (`rebind:to:`, `rebindMenuOf:to:`); these overrides apply after all the declarations of the anchor, whatever the order of the methods.

**Code.** `ClyCommandMap>>collectDeclarations`, `ClyCommandInteraction>>remove:`, `rebind:to:`, `overrideEntriesSuchThat:with:`, `applyOverrides`; `ClyCommandRegistry class>>ensureSystemSubscription`, `handleMethodChange:`, `handleClassChange:` (reset).

**Existing tests.** `ClyCommandMapTest`, `ClyCommandRegistryTest`.

**Scenarios.**
- `CMD-10.a` Given a method selected, when a package declares a new context menu command on `ClyMethod`, then the method's menu shows it; when the declaration is removed, it no longer does.
- `CMD-10.b` Given a package that rebinds a method command to other keys, then typing the new keys runs it and the menu shows them.

**Manual check.** None.

**Notes.** The shortcuts browser of NewTools lists Calypso's shortcuts from these entries (`ClyShortcutCommandEntry>>action`).

## CMD-11: Legacy class annotations (dropped)

**Behaviour.** Commands placed by class annotations (`Commander-Calypso-Compatibility`, deprecated) are still shown while that package is loaded (`ClyCommandRegistry>>legacyAnnotationsOf:`).

**Scenarios.** None: dropped from the Spec browser.
