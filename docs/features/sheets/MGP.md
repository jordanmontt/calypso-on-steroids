# MGP: method-group pane

Status: **draft**, to review. Code read on Pharo 15 (sources `b7a73b3`), 2026-11-30.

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

**Manual check.** That the checkboxes look right in their rows and react to a click (look and click).

**Notes.**
- The checkboxes are Morphic morphs built by domain objects (pain point P-03): refactoring R-03 must turn them into descriptions, as for the other decorations.
- The walkthrough saw the "instance side" checkbox appear on `Point` only after ticking `Object`, while the code drops it when there is no superclass below `Object`. The test of `MGP-03.d` settles when it shows.
