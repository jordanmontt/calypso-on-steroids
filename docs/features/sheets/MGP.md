# MGP: method-group pane

Status: **reviewed** 2026-11-30 (manual checks done for MGP-03, 08, 09). Code read on Pharo 15 (sources `b7a73b3`), 2026-11-30.

The third pane: what the user picks to narrow the methods of the selected classes. In "Methods" mode it lists method groups: the "instance side" group, the groups computed from the methods, and the protocols. In "Vars" mode it lists the variables. Its selection decides the methods shown (SEL-05).

- Built by `ClyFullBrowserMorph>>newMethodGroupView`: a tree whose groups expand into subgroups (`ClyMethodGroup class>>prepareSubgroupsQueryFrom:in:`), and which never restores its selection when its items change (`neverRestoreSelection`, SEL-01).
- Its query changes only through `ClyFullBrowserMorph>>changeMethodGroupQueryBy:`: `switchToMethodGroups` (`ClyAllMethodGroupsQuery`), `switchToVariables` (`ClyAllVariablesQuery`), `switchToMetaLevelScope:`, `restrictMethodVisibilityBy:`, and `classSelectionChanged` (the selected classes).
- With no group selected, the method pane shows all the methods of the selected classes (`showAllMethods`); with groups selected, the methods of their queries (`methodGroupSelectionChanged`, MTH-01).
- Selecting methods highlights the groups that include them (`methodSelectionChanged`, `highlightItemsWhich:`): the protocol of a method, or in "Vars" mode the variables it uses.
- Groups are sorted by descending priority, then by name (`ClyMethodGroup` class comment): "instance side" (10), "extensions" (9), the unclassified group (8), the protocols (1).

## MGP-01: Protocols of the selected classes (M)

**Behaviour.** One group per protocol of the selected classes, after the computed groups, by name. With several classes selected, a protocol they share is listed once and holds the methods of all of them. Empty protocols are listed too. Extension protocols (`*Package`) are not listed as protocols: their methods are under "extensions" (MGP-02). The protocol icons are DEC-01.

**How to trigger.** Select a class, or several.

**Code.** `ClyMethodsInProtocolGroupProvider>>buildGroupsFrom:` (`protocolsForAllMethods` of each class, one `ClyMethodsInProtocolGroup` per protocol). Its groups are static (`ClyMethodGroupProvider>>isStatic`): listed without checking that they hold a method.

**Edge cases.** A protocol named like a computed group; the unclassified protocol is a computed group (MGP-02), not a protocol row.

**Existing tests.** `ClyMethodsInProtocolGroupProviderTest`, `ClyAllMethodGroupsQueryTest` (as model tests).

**Scenarios.**
- `MGP-01.a` Given a class with protocols `printing` and `accessing`, when I select it, then the pane shows "instance side", then `accessing`, then `printing`.
- `MGP-01.b` Given two classes with a protocol `accessing` each, when I select both, then `accessing` is listed once and holds the methods of both.
- `MGP-01.c` Given a class with an empty protocol, when I select it, then the empty protocol is listed.

Selecting and deselecting a protocol: `SEL-05.c`, `SEL-06.a`.

**Manual check.** None.

## MGP-02: Computed groups (M core, P plugins)

**Behaviour.** Besides the protocols, groups computed from the methods:
- core: "instance side" or "class side" (every method of the side, always first, expanding into the inherited classes, MGP-03); "extensions" (the methods other packages add to the class, expanding into one group per extending package); the unclassified methods;
- plugins: abstract, overridden, overriding, required ("should be implemented"), deprecated, FFI calls, flags, breakpoints, failed tests, expected failures, undeclared.

A computed group is listed only when one of the selected classes' methods belongs to it. A group whose query is slow is computed in the background and shows a spinning icon until it is done (`ClyAsyncMethodGroup`). Their colours and icons are DEC-01.

**How to trigger.** Select a class.

**Code.**
- `ClyAllMethodGroupsQuery>>buildResult:` → `ClyAbstractClassScope>>methodGroupsDo:`, which asks each environment plugin for its group providers (`collectMethodGroupProviders`). The groups of static providers are always listed; the others (`ClySingleMethodGroupProvider`) only when a method of the scope is in them (`processDynamicMethodGroups:by:`, which goes over the methods once).
- Core providers (`ClyDefaultSystemEnvironmentPlugin>>collectMethodGroupProviders`): `ClyInheritedMethodGroupProvider`, `ClyMethodsInProtocolGroupProvider`, `ClyUnclassifiedMethodGroupProvider`, `ClyExtendedMethodGroupProvider`.
- Plugin providers: `ClyAbstractMethodGroupProvider`, `ClyOverriddenMethodGroupProvider`, `ClyOverridingMethodGroupProvider`, `ClyRequiredMethodGroupProvider` (inheritance analysis), `ClyDeprecatedMethodGroupProvider`, `ClyFFIMethodGroupProvider`, `ClyFlagMethodGroupProvider`, `ClyBreakpointMethodGroupProvider`, `ClyExpectedFailureMethodGroupProvider` (and the failed tests of the SUnit plugin), `ClyUndeclaredMethodGroupProvider`.
- The pane updates when a system change affects a group (`ClyAllMethodGroupsQuery>>isResult:affectedBy:`), or when a background group is done (`ClyAsyncQueryIsDone`).

**Edge cases.** A class side with no method still lists "class side"; a group whose last method is removed disappears (UPD).

**Existing tests.** One test class per provider (`ClyExtendedMethodGroupProviderTest`, `ClyUnclassifiedMethodGroupProviderTest`, `ClyFlagMethodGroupProviderTest`…), `ClyAllMethodGroupsQueryTest`.

**Scenarios.**
- `MGP-02.a` Given a class extended by package Q, when I select it, then "extensions" is listed; expanded, it shows a group for Q; selecting that group shows only Q's methods.
- `MGP-02.b` Given a class without extensions, when I select it, then "extensions" is not listed.
- `MGP-02.c` Given a class with an unclassified method, when I select it, then the unclassified group is listed and holds that method.
- `MGP-02.d` Given a class with a method sending `flag:`, when I select it, then the flags group is listed and holds that method.

**Manual check.** None.

**Notes.** Each plugin group is tested by its plugin as a model test; the scenarios here check one plugin group in the pane.

## MGP-03: Inherited methods (M)

**Behaviour.**
- Expanding "instance side" lists the selected class and its superclasses (and, with the traits plugin, the traits it uses), indented, from the superclass down (MGP-11 inverts it). Each row has a checkbox instead of an icon; the selected class's box is ticked.
- Ticking a superclass adds its methods to the method pane (in italic with their full name, DEC-13.b) and its protocols to this pane. Unticking it removes them. Unticking the last ticked class does nothing.
- When the classes have superclasses below `Object`, the "instance side" row shows the hierarchy icon and its own checkbox, which shows every inherited method except those of `Object` and `ProtoObject`.
- Selecting another class shows only that class's methods again.

**How to trigger.** Click the triangle of "instance side", then a checkbox.

**Code.**
- `ClyInheritedMethodGroup class>>withMethodQuery:andClassesInheritedFrom:`: the subgroups are `ClyAllClassesQuery` as `ClyMethodVisibilityGroupsResult withDefaultHierarchy`; its visibility level is `ClyFullVisibilityLevel`.
- `ClyInheritedMethodGroup>>decorateTableCell:of:` asks each visibility level to decorate the row: `ClySuperclassVisibilityLevel` puts a checkbox as the row's definition morph, `ClyFullVisibilityLevel` adds the hierarchy icon and a checkbox as an extra tool.
- `ClyMethodVisibilityMorph>>showInheritedMethods:` toggles the level (`ClyMethodVisibilityLevel>>toggleScope`) and sends `ClyFullBrowserMorph>>restrictMethodVisibilityBy:` with the new class scope, unless it is empty (`isBasedOnEmptyBasis`).
- `ClyFullVisibilityLevel>>activateExtraScope` adds only the "interesting" classes (`asInterestingClassScope`); the level is dropped when there are none (`ClyInheritedMethodGroup>>visibilityLevels:`, `isRedundant`).
- `classSelectionChanged` sets the scope back to the selected classes (`restrictedByScope: self defaultClassScopeForMethods`).

**Edge cases.** Several classes selected; a class whose only superclass is `Object` (no row checkbox); traits; the class side (MGP-04.b).

**Existing tests.** `ClyMethodVisibilityGroupsTest` (the order of the rows, as a model test).

**Scenarios.**
- `MGP-03.a` Given class B, subclass of A, subclass of `Object`, when I select B and expand "instance side", then it lists A then B, and only B is ticked.
- `MGP-03.b` Given then, when I tick A, then the method pane shows A's methods with B's, and A's protocols are listed.
- `MGP-03.c` Given then, when I untick A, then the method pane shows only B's methods.
- `MGP-03.d` Given B selected, when I tick the checkbox of "instance side", then A's methods are shown and `Object`'s are not.
- `MGP-03.e` Given A ticked, when I select another class, then the method pane shows only that class's methods.

**Manual check.** That the checkboxes look right in their rows and react to a click (look and click). Checked 2026-11-30.

**Notes.**
- The checkboxes are Morphic morphs built by domain objects (pain point P-03): refactoring R-03 must turn them into descriptions, as for the other decorations.
- The walkthrough saw the "instance side" checkbox appear on `Point` only after ticking `Object`, while the code drops it when there is no superclass below `Object`. The test of `MGP-03.d` settles when it shows.

## MGP-04: Instance side and class side (M)

**Behaviour.** The toolbar's "Inst. side" and "Class side" radio buttons (under the panes; "Inst. side" is the default) switch the pane to the other side of the same classes: "instance side" becomes "class side", the protocols and computed groups are those of the metaclasses, the method pane shows all the methods of that side, and the window title becomes "Class: X class". The inherited classes ticked in MGP-03 stay ticked. Everything is in bold on the class side (DEC-10). The group selection is dropped (the pane never restores it); the method selection comes back after a round trip (SEL-01.c).

**How to trigger.** Click "Class side" or "Inst. side" in the toolbar.

**Code.** `ClySwitchToClassSideCommand`, `ClySwitchToInstanceSideCommand` (`ClySwitchClassMetaLevelCommand>>executeRefactoring`, label `metaLevelScope defaultName capitalized`); `ClyFullBrowserMorph>>switchToMetaLevelScope:` (`ClyAllMethodGroupsQuery>>withMetaLevelScope:`, which keeps the classes of the scope); `buildTitleFromSelections`.

**Edge cases.** A class with no class-side method; "Vars" mode on the class side (class-side instance variables); a history step back to the instance side (HIS-01.c).

**Existing tests.** `ClyClassSideScopeTest`, `ClyBothMetaLevelClassScopeTest` (the scopes).

**Scenarios.**
- `MGP-04.a` Given a class with class-side method `create` in protocol `instance creation`, when I switch to the class side, then the pane shows "class side" and `instance creation`, the method pane shows `create`, and the window title is "Class: X class".
- `MGP-04.b` Given superclass A ticked on the instance side, when I switch to the class side, then A's class-side methods are shown too.
- `MGP-04.c` Given then, when I switch back to the instance side, then the pane shows "instance side" again and A is still ticked.

**Manual check.** None.

**Notes.** The inventory says "the previous selection on each side is restored": true for the method (SEL-01.c), not for the group.

## MGP-05: "Vars" mode (M)

**Behaviour.** The toolbar's "Methods" and "Vars" radio buttons (under the panes, shown when a class is selected) switch the pane between groups and variables. "Methods" is the default: the protocols and groups of MGP-01 to 04. In "Vars" mode the pane lists "instance side" (all the methods), a "Class variables" group when the classes have class variables (expanding into them), then, for each class defining instance variables (the selected classes and their superclasses), a gray header and its variables, from the superclass down (MGP-11 inverts it). Selecting a variable shows the methods that refer to it. Selecting a method highlights the variables it uses.

**How to trigger.** Click "Vars" in the toolbar.

**Code.** `ClySwitchToVariablesCommand`, `ClySwitchToMethodGroupsCommand` (`ClySwitchMethodViewModeCommand>>canBeExecuted`: a class is selected; labels `ClyVariable shortName`, `ClyMethodGroup shortName`); `ClyFullBrowserMorph>>switchToVariables` (`ClyAllVariablesQuery` from the classes and their inherited scope, as `ClyGroupedInstanceVariablesResult withDefaultHierarchy`); `ClyGroupedInstanceVariablesResult>>fillWithGroupedVariables:`, `addClassVariableGroup` (`ClyVariableReferencesQuery`); `methodSelectionChanged` (highlight).

**Edge cases.** A class without variables (only "instance side"); class-side instance variables; a variable shadowed in a subclass.

**Existing tests.** `ClyGroupedInstanceVariablesTest`, `ClyGroupedClassVariablesTest`, `ClyGroupedVariablesTest` (as model tests).

**Scenarios.**
- `MGP-05.a` Given class B with variable `y`, subclass of A with variable `x`, when I select B and switch to "Vars", then the pane shows "instance side", A with `x`, then B with `y`.
- `MGP-05.b` Given then, when I select `x`, then the method pane shows the methods that refer to `x`.
- `MGP-05.c` Given then, when I select a method that uses `y`, then `y` is highlighted.
- `MGP-05.d` Given a class with a class variable, when I switch to "Vars", then "Class variables" is listed and expands into that variable.
- `MGP-05.e` Given "Vars" mode, when I switch back to "Methods", then the protocols are listed again.

**Manual check.** None.

**Notes.** The inventory says the order of the classes is setting SET-05; in the code it is `ClySubclassHierarchy hierarchyForVariables`, the same state that MGP-11 inverts.

## MGP-06: Variable commands (P)

**Behaviour.** The variable menu and shortcuts: References ⌘N, Writers ⌘M, Browse, Inspect value ⌘I (also double click), Rename ⌘R, Remove ⌘X, Push up, Push down, Generate accessors, Generate lazy accessors, Abstract accessors, Protect, Merge into another, Move to class side, and the debug points (break or watch on read, write or access).

**Code.** Catalogue section `ClyFullBrowserVariableContext`.

**Scenarios.** Covered by C3.

## MGP-07: Protocol commands (M)

**Behaviour.** The group menu and shortcuts: Show in method browser (also double click), Class refs., Rename ⌘R, New protocol, Convert to protocol, Convert to extension, Categorize all uncategorized, Remove empty protocols, Remove ⌘X, Generate accessors, Abstract instance variables, and the class commands Realize class and Remove.

**Code.** Catalogue section `ClyFullBrowserMethodGroupContext`.

**Scenarios.** Covered by C3.

**Notes.** The inventory lists "Browse": no such group command is registered; "Show in method browser" is what the double click does.

## MGP-08: Drop methods on a group (P)

**Behaviour.** Dropping methods on a protocol moves them into it; on an extension package group, makes them extensions of that package. They can also be dropped on "instance side" (see the notes).

**Code.** `ClyMoveMethodsToGroupCommand` (catalogue, `dragAndDrop` on `ClyMethodsInProtocolGroup`, `ClyExternalPackageMethodGroup`, `ClyAllMethodGroup`); the group's `importMethods:`.

**Existing tests.** None.

**Scenarios.**
- `MGP-08.a` Given method `x` in protocol `accessing`, when it is dropped on protocol `printing`, then `x` is in `printing`.
- `MGP-08.b` Given method `x` of class C, when it is dropped on the extension group of package Q, then `x` is an extension of Q.

**Manual check.** The drag itself (T-09). Checked 2026-11-30.

**Notes.** What a drop on "instance side" does to the method's protocol is to be found by a test before we write its scenario.

## MGP-09: Drop a protocol on a class (P)

**Behaviour.** Dragging a protocol onto a class moves all its methods to that class, in a protocol of the same name; the original class loses them and its emptied protocol. On the class side, they go to the class side. Only protocols can be dragged, not computed groups. Dropping it on a package instead makes it an extension of that package (PKG-08).

**Code.** `ClyMoveMethodGroupToClassCommand` (catalogue, `dragAndDrop` on `ClyClass`; `canBeExecuted`: the group is editable, so only protocols), which runs `SycMoveMethodsToClassCommand` per group: a move method refactoring, which removes the protocol it leaves empty.

**Existing tests.** None.

**Scenarios.**
- `MGP-09.a` Given protocol `accessing` of class A with method `x`, when it is dropped on class C, then C has `x` in `accessing`, and A has neither.

**Manual check.** The drag itself (T-09). Checked 2026-11-30.

## MGP-10: "See class side" button (P)

**Behaviour.** DEC-11.

**Scenarios.** Covered by `DEC-11.a`.

## MGP-11: Invert hierarchy (P)

**Behaviour.** "Invert hierarchy", in the Extras submenu of "instance side" and of the variables, reverses the order of the classes: in MGP-03 the class comes before its superclasses, in "Vars" mode its variables come before theirs. The order is kept for every browser and every later session of the image. Inverting again should bring the first order back, but it does not (bug B-09, found by you on 2026-11-30).

**How to trigger.** In "Methods" mode, select a class, right-click "instance side" (the first row of the third pane), then Extras ▸ Invert hierarchy. In "Vars" mode, right-click a variable, then the same.

**Code.** `ClyInvertMethodVisibilityHierarchyCommand` (`canBeExecuted` on `ClyInheritedMethodGroup`; `ClySubclassHierarchy invertMethodVisibilityHierarchy`, then `switchToMethodGroups`), `ClyInvertVariableOrderCommand` (on `ClyVariableMethodGroup`; `invertVariableHierarchy`, then `switchToVariables`). Both are registered for both kinds of item with the same label; `canBeExecuted` keeps the right one.

**Existing tests.** None.

**Scenarios.**
- `MGP-11.a` Given B, subclass of A, with "instance side" expanded, when I invert the hierarchy, then B is listed before A.
- `MGP-11.b` Given "Vars" mode on B, when I invert the hierarchy, then B's variables are listed before A's.
- `MGP-11.c` Given the hierarchy inverted, when I invert it again, then A is listed before B again. Today it is not (bug B-09): an expected failure on Morphic.

**Manual check.** None.

**Notes.**
- B-09: the cause is not found. Each command flips a flag kept in a class variable (`ClySubclassHierarchy class>>invertMethodVisibilityHierarchy`, `ClyClassHierarchy>>inverted`), which reads as a correct toggle; with the traits plugin loaded, the order of the rows comes from `ClyTraitUserHierarchy class>>hierarchyForMethodVisibility`, which combines that flag with a trait hierarchy. The test of `MGP-11.c` will show where it breaks.
- The order is class state shared by every browser, as the package filter (FLT-01): a test that inverts it must put it back.
