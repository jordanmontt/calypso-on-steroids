# DEC: table decorations

Status: **reviewed** 2026-11-30 (manual checks done for DEC-02, 07). Code read on Pharo 15 (sources `b7a73b3`), 2026-11-27.

The icons, buttons, fonts and colours of the rows in the four panes and in the other Calypso tables. They tell the user what an item is (a test class, an extension, an abstract method) before they click it. Refactoring R-03 changes this code most: today each decorator changes the cell morph directly, so a Spec table cannot reuse them; R-03 turns them into descriptions (an icon, an emphasis, a colour, a button) that any table can render.

- A decorator is a class whose behaviour is all on the class side, a subclass of `ClyTableDecorator`. It is registered for a kind of item (or a browser context) in a `<calypsoCommands>` method: `aCommandMap tableDecorators add: ClyClassIconTableDecorator` (for example `ClyClass class>>calypsoSystemToolsCoreCommandsIn:`).
- For each row, `ClyQueryViewMorph>>decorateMainTableCell:of:` and `decorateTableCell:of:` ask `ClyCommandRegistry default activeActivationsOf: #tableDecorators inContext:` for the decorators of that item, in ascending `priority`, so the one with the largest priority wins where two set the same property.
- A decorator says whether it applies with `wantsDecorateTableCellOf:` (usually: the item is marked with a tag computed by the queries, such as `ClyAbstractItemTag`), and it is skipped when the browser lacks its plugin (`browserPluginClass`, `ClyTableDecorator class>>wantsDecorateTableCellInContext:`).
- The main column can get a definition icon or morph (`definitionIcon:`, `definitionMorph:`), extra icons and tools (`addExtraIcon:`, `addExtraTool:`), a label emphasis and colour, and a tooltip. Other columns only get the label style.
- Besides decorators, two things style rows: method groups decorate themselves (`ClyItemGroup>>decorateTableCell:of:` and subclasses, through `ClyGroupItemTableDecorator`), and the class and method panes set their names in display blocks (`ClyFullBrowserMorph>>specifyClassItemNameOn:for:`, `specifyMethodItemNameOn:for:`).

The scenarios below use fixture classes built by the tests (`factory newClass` and compiled methods), as the TAB tests do. A test reads a row's decoration through the driver (for example its definition icon name, its emphasis, its colour), in browser terms.

## DEC-01: Group rows (M)

**Behaviour.** In the method-group pane:
- Protocols named `private…` show the private icon; `initial…`, `class initial…`, `releas…`, `releaz…`, `finali…` show the protected icon.
- Extension groups (methods of the class in another package) show the extension icon. Their name is bold when the group's package is part of the package selection, in the extension colour otherwise.
- Groups computed by the browser, not edited by the user ("instance side", "extensions", "overridden", "flags"…), are in the frozen colour (blue in the default theme).
- Some computed groups have their own style: unclassified, failed tests, unimplemented, active breakpoints and undeclared in red (the last two with a debug icon); deprecated struck out; flags with the flag icon; FFI with its icon.
- The groups of inherited methods ("instance side" and its superclass levels) get a visibility tool: the hierarchy icon and a control to show superclass methods (MGP area).

**How to trigger.** Select a class.

**Code.**
- `ClyGroupItemTableDecorator class>>decorateMainTableCell:of:` delegates to the group, `groupItem actualObject decorateTableCell:of:`.
- `ClyItemGroup>>decorateTableCell:of:` (frozen colour when `isEditableGroup` is false), `ClyMethodsInProtocolGroup>>decorateTableCell:of:` (icons by name), `ClyExternalPackageMethodGroup>>decorateTableCell:of:` (extensions).
- `ClyMethodGroup>>decorateTableCell:of:` → its query's `decorateMethodGroupTableCell:of:` (`ClyUnclassifiedMethodsQuery`, `ClyFailedTestMethodsQuery`, `ClyDeprecatedMethodsQuery`, `ClyFlaggingMethodsQuery`, `ClyFFIMethodQuery`, `ClyActiveBreakpointsQuery`, `ClyUndeclaredMethodsQuery`, `ClyUnimplementedMethodsQuery`, `ClyAllExtensionMethodsQuery`; `ClyCompositeQuery` asks each subquery).
- `ClyInheritedMethodGroup>>decorateTableCell:of:` → each visibility level (`ClyFullVisibilityLevel`, `ClySuperclassVisibilityLevel`, `ClySingleTraitVisibilityLevel`).

**Edge cases.** A protocol that is both private and an extension (the extension group is a different row); class side (DEC-10); a group whose query runs in the background shows a spinning icon until it is done (`ClyAsyncMethodGroup`).

**Existing tests.** None on the decoration; the queries that compute the groups are tested in `Calypso-SystemQueries-Tests`.

**Scenarios.**
- `DEC-01.a` Given a class with protocols `private` and `initialization`, then `private` shows the private icon and `initialization` the protected icon.
- `DEC-01.b` Given a class extended by another package, then the extension group shows the extension icon, in bold when that package is selected and in the extension colour otherwise.
- `DEC-01.c` Given a class, then the computed groups ("instance side", "extensions") are in the frozen colour and the user's protocols are not.
- `DEC-01.d` Given a class with an unclassified method, then the unclassified group is in red.

**Manual check.** None.

**Notes.** Decoration is spread over groups, queries and visibility levels, not only decorators: R-03 must cover all of them ("per family", plan).

## DEC-02: Test result icons (P)

**Behaviour.** Test classes, test methods, tested methods, packages and class groups with tests show a circle in their row: gray when not run, green, yellow or red after a run. Clicking it runs the tests of that row and updates the circle.

**How to trigger.** Select a package with tests; click the circle.

**Code.** `ClyCommandBasedTableDecorator` (priority 1000, registered for every browser context) adds one button per command of the `#tableIcons` interaction that can run on the item: `ClyCommand>>decorateTableCell:using:`. The SUnit plugin declares `ClyRunTestsFromClassesCommand`, `ClyRunTestsFromMethodsCommand`, `ClyRunCoveringTestMethodsCommand`, `ClyRunTestsFromPackagesCommand`, `ClyRunTestsFromClassGroupCommand` (`ClyMethod class>>calypsoSystemPluginsSUnitBrowserCommandsIn:` and the same for classes, packages and class groups); the icon comes from the last test result (`ClyRunTestsFromMethodsCommand>>iconName`).

**Edge cases.** A method that is not a test but is covered by tests (`ClyRunCoveringTestMethodsCommand`); class scripts get a run icon the same way (`ClyRunClassScriptCommand`).

**Existing tests.** `ClyCommandRegistryTest>>testActivationsAreSortedByPriority` (the order of table icons), none on the icons in a pane.

**Scenarios.**
- `DEC-02.a` Given a test class never run, then its test methods show the gray icon.
- `DEC-02.b` Given then, when I click the icon of a passing test, then it turns green.
- `DEC-02.c` Given a parameterised test class, when I click its icon, then every case of its matrix runs. Today it does not (bug B-08): an expected failure on Morphic.

**Manual check.** That the circle reacts to a click (look and click). Checked 2026-11-30. Covered by the command parity check for which rows have it (C3).

**Notes.** These are commands, so the command placement parity check (C3) compares where they appear; the scenarios here pin the result icon. Running a parameterised test class does not run its whole matrix (bug B-08, found by you on 2026-11-30); the Spec browser must run it.

## DEC-03: Package and project rows (M)

**Behaviour.** Packages show the package icon, packages without classes the empty package icon. In Projects mode, projects show the coloured package icon, and their children shift with them when a project is collapsed (full indentation).

**How to trigger.** Look at the package pane; switch to Projects.

**Code.** `ClyPackageIconTableDecorator` (`definitionIcon: #package`), `ClyEmptyPackageTableDecorator` (priority one above, `#emptyPackage`, when the package item has no class children), registered in `Package class>>calypsoSystemToolsCoreCommandsIn:`. `ClyProjectIconTableDecorator` (`#packageColored`, `Project class>>calypsoSystemToolsCoreCommandsIn:`). `ClyProjectTableIndentationDecorator` (`useFullIndentation` for rows under a project, `ClyFullBrowserContext class>>calypsoSystemToolsFullBrowserCommandsIn:`).

**Edge cases.** A package whose only classes are extensions; a package emptied while shown (UPD).

**Existing tests.** None.

**Scenarios.**
- `DEC-03.a` Given a package with classes and an empty package, then the first shows the package icon and the second the empty package icon.
- `DEC-03.b` Given Projects mode, then a project shows the project icon.

**Manual check.** None.

## DEC-04: Class icons (M)

**Behaviour.** Each class shows its icon (`systemIconName`: test case, exception, trait, plain class…).

**How to trigger.** Look at the class pane.

**Code.** `ClyClassIconTableDecorator class>>decorateMainTableCell:of:` looks the class up by name in the image (`Object environment at:`) and asks its `systemIconName`, so a remote class gets the icon of the local one. Its superclass `ClyClassTableDecorator class>>decorateTableCell:of:` also sets a tooltip on the name (see the notes).

**Edge cases.** A class not present locally gets the `Object` icon; a ring class (comment `content`).

**Existing tests.** None.

**Scenarios.**
- `DEC-04.a` Given a test case class and a plain class, then each shows its own system icon.

**Manual check.** None.

**Notes.** The code gives each class name a tooltip with the first three lines of its comment (or "There is no comment!"), but it never shows: you hovered a class for a long time on 2026-11-27 and got nothing (bug B-07). Whether the Spec browser shows such a tooltip is a separate decision.

## DEC-05: Abstract classes and methods (P)

**Behaviour.** Abstract classes and abstract methods (sending `subclassResponsibility`) are in italic, in a lighter colour; abstract methods also show the abstract icon.

**Code.** `ClyAbstractClassTableDecorator` and `ClyAbstractMethodTableDecorator` (priority 700), active only with `ClyInheritanceAnalysisBrowserPlugin`, for items marked `ClyAbstractItemTag`.

**Existing tests.** The tag is computed by queries tested in `Calypso-SystemPlugins-InheritanceAnalysis-Queries-Tests`; none on the style.

**Scenarios.**
- `DEC-05.a` Given an abstract method, then it is in italic and shows the abstract icon; its class is in italic.

**Manual check.** None.

## DEC-06: Uncommented classes, comment rows (P)

**Behaviour.** A class without comment shows an extra warning icon with the tooltip "There is no comment!". Class comments listed in a table show the comment icon.

**Code.** `ClyUncommentedItemTableDecorator` (`addExtraIcon: #uncommentedClass`, for items marked `ClyNoCommentTag`, so it adds to the class icon instead of replacing it). `ClyClassCommentTableDecorator` (`#comments`, for `ClyClassComment` items).

**Existing tests.** None.

**Scenarios.**
- `DEC-06.a` Given a class without comment, then its row shows the uncommented icon next to its class icon.

**Manual check.** None.

**Notes.** Comment rows appear in the query browser, which may be retired (D-08).

## DEC-07: Override arrows (P)

**Behaviour.** A method overriding a superclass method shows an up arrow, one overridden in subclasses a down arrow, both when both hold. Each arrow is a button opening the overridden or overriding methods.

**Code.** `ClyOverriddenMethodTableDecorator class>>decorateMainTableCell:inContext:` (priority 800), with `ClyShowOverriddenMethodsCommand` and `ClyShowOverridingMethodsCommand`, for items marked `ClyOverridingMethodTag` or `ClyOverriddenMethodTag`.

**Existing tests.** None on the arrows.

**Scenarios.**
- `DEC-07.a` Given a method overridden in a subclass, then it shows the down arrow; the subclass's method shows the up arrow.

**Manual check.** That clicking an arrow opens the other methods. Checked 2026-11-30.

## DEC-08: Deprecated items (P)

**Behaviour.** Deprecated methods, and the deprecated group, are struck out.

**Code.** `ClyDeprecatedItemTableDecorator` (for items marked `ClyDeprecatedItemTag`, registered for every system browser context), `ClyDeprecatedMethodsQuery>>decorateMethodGroupTableCell:of:`.

**Existing tests.** None on the style.

**Scenarios.**
- `DEC-08.a` Given a method sending `deprecated:`, then it is struck out.

**Manual check.** None.

**Notes.** The inventory says "packages, groups, methods": the decorator applies to any item marked deprecated; in the image only methods and the deprecated group are marked.

## DEC-09: Method markers (P)

**Behaviour.** Methods show an icon for a flag (tooltip "Method has a flag"), a halt ("halt call inside method", only without a breakpoint), an FFI call, and a method coming from a trait (only when the selected class is not the trait itself). Methods using undeclared variables are in red.

**Code.** `ClyFlagMethodTableDecorator` (priority 900), `ClyHaltMethodTableDecorator` (900), `ClyFFIMethodTableDecorator`, `ClyTraitMethodDecorator` (200, `wantsDecorateTableCellInContext:` checks the defining trait), `ClyUndeclaredMethodTableDecorator`. Each registered by its plugin on `ClyMethod`.

**Edge cases.** A method with a flag and a halt: both have priority 900, so the order between them decides (not pinned).

**Existing tests.** None on the icons.

**Scenarios.**
- `DEC-09.a` Given a method sending `flag:`, then it shows the flag icon.
- `DEC-09.b` Given a class using a trait, then the trait's methods show the trait icon; selecting the trait itself, they do not.
- `DEC-09.c` Given a method referring to an undeclared variable, then it is in red.

**Manual check.** None.

## DEC-10: Bold on the class side (M)

**Behaviour.** On the class side, the method groups, the "all methods" group and the variables are in bold, so the user sees at once which side they browse.

**Code.** `ClyClassSideBoldTableDecorator` (when the browser's `metaLevelScope` is `ClyClassSideScope`), registered for method groups (`ClyFullBrowserMethodGroupContext`) and variables (`ClyFullBrowserVariableContext`); `ClyAllMethodGroup>>decorateTableCell:of:` does the same for its own row.

**Existing tests.** None.

**Scenarios.**
- `DEC-10.a` Given a class, when I switch to the class side, then the method groups are in bold; back on the instance side, they are not.

**Manual check.** None.

**Notes.** The methods themselves are not in bold: the inventory's "method groups and methods" (class comment) is wrong for methods.

## DEC-11: "See class side" button (P)

**Behaviour.** A protocol or method named "see class side" (or "seeClassSide") shows a forward button that switches the browser to the class side.

**Code.** `ClyClassSideLinkTableDecorator` (priority 100000, replaces the definition icon), with `ClySwitchToClassSideCommand`; registered for protocol groups and full browser method contexts.

**Existing tests.** None.

**Scenarios.**
- `DEC-11.a` Given a class with a protocol `see class side`, when I click its button, then the browser shows the class side.

**Manual check.** None.

## DEC-12: Critique rows (P)

**Behaviour.** In the critiques table of a method editor (EDT-12), each critique shows its severity icon, rows alternate background colours, and critiques offer their commands as table icons.

**Code.** `ClyCritiquesTableDecorator` (with `ClyCriticBrowserPlugin`), registered in `ReAbstractCritique class>>calypsoSystemPluginsCriticBrowserCommandsIn:`.

**Existing tests.** None.

**Scenarios.** Covered by EDT-12 (the critiques of an editor).

## DEC-13: Extensions and inherited methods in the class and method panes (M)

**Behaviour.**
- A class or method defined in a package that is not part of the package selection is in the extension colour (gray).
- With several packages selected, classes show their full name with their package; with several classes selected, methods show `Class>>selector`.
- A method of another class (shown when superclass methods are visible) is in italic with its full name.

**Code.** The display blocks of the panes, not decorators: `ClyFullBrowserMorph>>newClassView` → `specifyClassItemNameOn:for:`, `newMethodView` → `specifyMethodItemNameOn:for:` (`isPackagePartOfSelection:`, `printFullNameOf:`).

**Existing tests.** None.

**Scenarios.**
- `DEC-13.a` Given a package extending a class of another package, when I select the class in the extending package, then the methods of the class's own package are in the extension colour and the extension methods are in the normal colour.
- `DEC-13.b` Given superclass methods shown, then an inherited method is in italic with its full name.
- `DEC-13.c` Given a package extending a class of another package, when I select the class in its own package, then its own methods are in the normal colour and the extension methods are in the extension colour.

**Manual check.** None.

**Notes.** R-03 must move these display rules too, or the Spec panes lose them.
