# MTH: method pane

Status: **reviewed** 2026-11-30 (manual checks done for MTH-04, 06, 07). Code read on Pharo 15 (sources `b7a73b3`), 2026-11-30.

The fourth pane: the methods of the selected method groups or variables, or of the whole classes when none is selected (MGP). Selecting a method opens its editor (EDT) and highlights its groups (SEL-03).

- Built by `ClyFullBrowserMorph>>newMethodView`: a flat list whose rows are named by `specifyMethodItemNameOn:for:` (DEC-13), with `#methodSelectionChanged`.
- Its query is set by the method-group pane: `methodGroupSelectionChanged` (the selected groups, sorted by `ClySortMethodBySelectorFunction`) or `showAllMethods`.
- Most of what a row shows is decoration (DEC), and most of what the user does with a method is a command (CMD, C3). This sheet keeps what is specific to the pane.

## MTH-01: The methods of the selection, sorted (M)

**Behaviour.** The methods of the selected groups, or of all the selected classes when no group is selected. Binary selectors (`+`, `=`) come first, then the others by name; two methods with the same selector (several classes, or inherited methods shown) are ordered by class name. With several classes selected, each row reads `Class>>selector`; methods of other packages are in the extension colour (DEC-13).

**How to trigger.** Select a class, then a group.

**Code.** `ClyFullBrowserMorph>>methodGroupSelectionChanged` (`ClySortedQueryResult using: ClySortMethodBySelectorFunction ascending`), `showAllMethods` (`ClyAllMethodsQuery sortedFrom:`); `ClySortMethodBySelectorFunction>>collate:with:`.

**Edge cases.** Two groups selected that share a method (whether it is listed once is not checked in the code); a binary selector inherited from a superclass.

**Existing tests.** `ClySortMethodBySelectorFunctionTest` (as a model test).

**Scenarios.**
- `MTH-01.a` Given a class with methods `zeta`, `alpha` and `+`, when I select it, then the method pane shows `+`, `alpha`, `zeta`.
- `MTH-01.b` Given classes A and B with a method `x` each, when I select both, then the method pane shows `A>>x` then `B>>x`.

The sort within one class and the protocol filter are also checked by `SEL-05.b` and `SEL-05.c`.

**Manual check.** None.

## MTH-02: Method rows (M)

**Behaviour.** The decorations of a method row: override arrows (DEC-07), abstract (DEC-05), trait, halt, flag, FFI and undeclared markers (DEC-09), deprecated (DEC-08), the test circle (DEC-02), the class script icon (MTH-05), bold on the class side (DEC-10), the extension colour and inherited methods in italic (DEC-13).

**Scenarios.** Covered by the DEC scenarios listed above.

## MTH-03: Method commands (M)

**Behaviour.** The method menu and shortcuts, as captured in the walkthrough (§3): Browse ⌘B, Find method ⌘F, Implementors ⌘M, Senders ⌘N, Versions ⌘V, Hierarchical implementors ⌘H, Rename ⌘R, Remove ⌘X, Move to class side ⌘T,C, Move to instance side ⌘T,I, Pull up ⌘P,U, Push down ⌘P,D, Jump to test method ⌘H,J, the Debug Points, Refactorings and Extra menus; the menu shows the shortcut labels, chords included. Implementors and Senders are also toolbar buttons.

**Code.** Catalogue section `ClyMethod`.

**Scenarios.** Covered by C3.

## MTH-04: Run and debug tests (P)

**Behaviour.** On a test method, ⌘T runs it, ⌘D debugs it, ⇧⌘D debugs its `setUp`, ⌘T,O opens the test method of a method. On a method that is not a test, the circle and ⌘T run the tests that cover it. The circle itself is DEC-02.

**How to trigger.** Click the circle of a method, or select it and press the shortcut.

**Code.** `ClyRunTestsFromMethodsCommand` (`runTest:of:`, which sends `debug:`), `ClyRunCoveringTestMethodsCommand`, `ClyDebugTestCommand`, `ClyDebugTestSetupCommand`, `ClyOpenTestMethodCommand` (catalogue, `ClyMethod`, `tableIcons` and `shortcuts`).

**Edge cases.** A parameterised test (B-08); a test of an abstract test class, run for each concrete subclass selected (`targetTestCasesFor:`).

**Existing tests.** None in the browser.

**Scenarios.**
- `MTH-04.a` Given method `m` not a test, covered by a passing test of its test class, when I click the circle of `m`, then that test runs and the circle turns green.
- `MTH-04.b` Given method `m` not a test, covered by a test, when I press ⌘T on it, then that test runs. Today the Debug Points menu opens instead (bug B-10): an expected failure on Morphic.

**Manual check.** ⌘T, ⌘D and ⇧⌘D on a test method (T-09). Tried 2026-11-30 on a method that is not a test but has a circle (`IceGitHubOpenOnGithubAction>>organisation:`): ⌘T opens the Debug Points menu (Break on, Configure Breakpoint, Watch) instead of running the covering tests (bug B-10); ⌘D does nothing, as expected for a method that is not a test. On a test method (checked 2026-11-30): ⌘T runs it, ⌘D debugs it, ⇧⌘D debugs its `setUp` and then the test.

**Notes.** Four commands of the method pane are bound to ⌘T in the catalogue: the two run-tests commands and two `ClyOpenMenuGroupCommand` entries (one from the debug points plugin, one from the core tools). Which one runs is decided by `canBeExecuted` and the order of the commands: on a test method the run-tests command wins, on a covered method that is not a test the Debug Points menu wins (B-10). The CMD sheet and C3 must pin the order for every shortcut shared this way.

## MTH-05: Run class scripts (P)

**Behaviour.** A class-side method without argument shows a run icon when it is a class script: `initialize`, a method marked `<script>` or `<sampleInstance>`, or a method named `example…` or marked `<example>`. A method of either side marked `<script: 'code'>` shows it too. Clicking the icon runs the script on the selected class when it implements it (a subclass runs an inherited script), on its defining class otherwise.

**How to trigger.** On the class side, click the icon of the method.

**Code.** `ClyRunClassScriptCommand` (catalogue, `tableIcons` on `ClyMethod`; `prepareFullExecution` picks the class), `ClyClassScript class>>detectInMethod:ifAbsent:` and its subclasses `ClyClassInitializationScript`, `ClyEvaluationScript`, `ClyEvaluationScriptWithArgument`, `ClyExampleScript`, `ClySampleInstanceScript` (`isImplementedByMethod:`, `canBeProvidedByMethod:`).

**Edge cases.** An instance-side method named `example…` (no icon); an `example…` method that is also `<sampleInstance>` (one icon, the sample instance one).

**Existing tests.** None.

**Scenarios.**
- `MTH-05.a` Given a class-side method `exampleRun` that records it was run, when I click its icon, then it has run.
- `MTH-05.b` Given an instance-side method `exampleRun`, then its row has no run icon.

**Manual check.** None.

## MTH-06: Find method (P)

**Behaviour.** ⌘F in the method pane opens the dialog "Choose method", listing the selectors of the methods the pane shows; choosing one selects it.

**Code.** `ClyFindMethodInBrowserCommand` (catalogue `ClyFullBrowserMethodContext`, ⌘F; `prepareFullExecution` opens `StBrowserSearchPresenter`, `executeRefactoring` sends `selectMethod:`).

**Existing tests.** None.

**Scenarios.** None: the dialog is modal and Spec, it is checked by hand.

**Manual check.** Select a class, click a method, press ⌘F, type part of another selector, press Enter: that method is selected. Checked 2026-11-30.

**Notes.** Answers K-5 for methods (CLS-09 for classes).

## MTH-07: Drag methods (P)

**Behaviour.** Methods can be dropped on a class (moved there with a move method refactoring), on a package (PKG-08), or on a group (MGP-08).

**Code.** `SycMoveMethodsToClassCommand` (catalogue, `dragAndDrop` on `ClyClass`).

**Scenarios.**
- `MTH-07.a` Given method `x` of class A, when it is dropped on class C, then C has `x` and A does not.

The other drops: `PKG-08.a`, `MGP-08.a`, `MGP-08.b`.

**Manual check.** The drag itself (T-09). Checked 2026-11-30.

## MTH-08: Several methods selected (M)

**Behaviour.** With two methods selected, the editor of the first stays and a Diff tab is added last (TAB-08); every group that holds one of them is highlighted (SEL-03).

**Scenarios.** Covered by `TAB-08.a` and `SEL-03.a`.
