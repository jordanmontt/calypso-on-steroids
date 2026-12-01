# CMD: commands and interactions

Status: **draft**, to review. Code read on Pharo 15 (sources `b7a73b3`), 2026-12-01.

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
- `CMD-01.d` Given a class with methods selected and no method selected, when I right click the empty area below the last method, then no menu opens (B-04: fails on Morphic today, a debugger opens).
- `CMD-01.e` Given a class selected and no method group selected, when I right click the empty area below the last group, then no menu opens (B-04: fails on Morphic today, a debugger opens).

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
- `CMD-02.b` Given method `m` of class A, and test class ATest with `testM`, when I select `m` and type ⌘H then ⌘J, then `ATest>>testM` is shown (`ClyJumpToTestMethodCommand`, which creates the test method when it is missing). Today ⌘H runs Hierarchical implementors at once (bug B-11): an expected failure on Morphic.
- `CMD-02.c` Given a class selected, when I type ⌘T, then the class refactorings menu opens.

**Manual check.** Real key presses (T-09): ⌘N and ⌘H,⌘J on a method, ⌘T on a class. Checked 2026-12-01: ⌘N and ⌘T work; ⌘H,⌘J cannot be typed, ⌘H opens the hierarchical implementors as soon as it is pressed (B-11).

**Notes.**
- K-4: shared keys are little known; making them discoverable is for later.
- B-11 (⌘H,⌘J unreachable): ⌘H alone is the shortcut of Hierarchical implementors (`ClyShowMethodInheritanceCommand`), declared in a method that sorts before the SUnit one, and a whole shortcut runs at once (third rule above), so the chord never gets its second key, although the menu shows it. The Spec browser must give the two commands keys that do not collide.
- B-10 (⌘T on a covered method opens the Debug Points menu): the four ⌘T entries of `ClyMethod` all have priority 0, and the declaration method of the debug points plugin (`calypsoSystemPluginsDebugPointsBrowserCommandsIn:`) sorts before the SUnit one, so its menu comes first. That explains what you saw on `organisation:`, but not that ⌘T runs the test on a test method: the test of `MTH-04.b` will show it.
- The spike found that Spec dispatches keys differently: it waits as soon as the typed keys begin a longer bound sequence, which broke ⌘M (⌘M,⌘C is declared for classes) and ⌘T (⌘T,⌘O for methods); and Spec lists have their own ⌘T (show the context menu), which wins over Calypso's.

## CMD-03: Toolbar (M)

**Behaviour.** The toolbar under the panes shows the toolbar commands of every navigation context of the browser (packages, classes, groups, methods), group by group with a separator between groups, each group sorted by order then by name. A command can draw its own widget: the mode switches are radio buttons (`ClySwitchBrowserModeCommand`). It is rebuilt when the selection changes. The buttons themselves are BRW-12.

**Code.** `ClyToolbarMorph>>updateItems`, `ClyCommandGroupBuilder>>buildToolbarOf:contexts:`, `ClyCommandGroupMenuRenderer>>renderToolbarOf:on:`, `renderToolbarItem:on:` (`toolbarItemFor:`, else a `ClyBrowserButtonMorph`).

**Scenarios.** Covered by BRW-12 and C3.

**Notes.** Not tried by the spike: still Morphic.
