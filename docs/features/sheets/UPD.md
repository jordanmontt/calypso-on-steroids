# UPD: live update

Status: **reviewed** 2026-12-01 (no manual check needed). Code read on Pharo 15 (sources `b7a73b3`), 2026-12-01.

How the browser follows changes made elsewhere: a method compiled in another tool, a class removed by a refactoring, a test run. The panes, the selection, the tabs and the decorations follow without the user doing anything.

- `ClyNavigationEnvironment>>systemChanged:` receives the system announcements and passes them to every cached query result (`handleSystemChange:`).
- `ClyQueryResult>>handleSystemChange:` asks its query whether it is affected (`isResult:affectedBy:`); when it is, it announces `ClyEnvironmentChanged` to its subscribers, the data sources of the panes.
- `ClyDataSource>>itemsChanged` marks the data source dirty and schedules it; `ClyDataSourceUpdateScheduler` runs the updates later, in the UI process.
- Plugins add their own changes: the inheritance plugin (UPD-04), the SUnit plugin after a test run (DEC-02).

Most of what the user sees after an update is described in other sheets: the selection (SEL-02), the tabs (TAB-05, TAB-06), the editor in conflict (EDT-13). This sheet keeps the update itself and what no other sheet covers.

## UPD-01: Panes follow system changes, deferred and batched (M)

**Behaviour.** When something changes elsewhere, every pane whose list is affected is rebuilt: a method added or removed, a class added, removed or renamed, a group that appears or empties. The update does not happen during the change but just after: all the changes of one command (a refactoring that touches 20 methods) give one rebuild of each pane.

**How to trigger.** Compile, remove or rename something in another browser, a Playground or a refactoring, while the browser shows it.

**Code.**
- `ClyNavigationEnvironment>>systemChanged:` → `handleSystemChange:` (each cached `ClyQueryResult`).
- `ClyQueryResult>>handleSystemChange:` (`isResult:affectedBy:`, then `itemsChanged`: `forceRebuild` and `ClyEnvironmentChanged` to the subscribers).
- `ClyDataSource>>itemsChanged`: when already dirty, nothing; otherwise `dirty := true` and `scheduleUpdate`.
- `ClyDataSourceUpdateScheduler>>register:` (an `AtomicSharedQueue`), `processQueue` (a process at background priority + 1 that takes every data source queued so far), `runUpdateFor:` (`MorphicUIManager new defer:`).
- `ClyDataSource>>runUpdate`: skipped when closed or no longer dirty; otherwise `updateItemCache`, `updateExpandingItems`, `queryView itemsChangedIn:` (the selection, SEL-02), `tableRefresh`.

**Edge cases.** A change to something no pane shows (no rebuild); a data source closed before its update runs; the user acting on a pane while its update is pending (`runUpdate` can be forced, the deferred one is then skipped, see the comment of `itemsChanged`); a package whose last class is removed (DEC-03).

**Existing tests.** `ClyQueryNavigationResultTest>>testItemsChangedNotificationShouldResetItems`, `ClyAsyncQueryResultTest>>testItemsChangedNotificationShouldNotResetExistingItems` (the model, not the panes).

**Scenarios.**
- `UPD-01.a` Given class `C` selected, when method `m` is added to `C` elsewhere, then the method pane lists `m`.
- `UPD-01.b` Given package `P` selected, when class `D` is added to `P` elsewhere, then the class pane lists `D`.
- `UPD-01.c` Given class `C` selected, with method `m` alone in protocol `p`, when `m` is removed elsewhere, then the method-group pane no longer lists `p`.

The batching is not a scenario: it is a matter of speed, not of what the user sees. The Spec browser keeps the scheduler and changes only where it sends the update (G-24).

**Manual check.** None.

## UPD-02: Selection and expansion survive updates (M)

**Behaviour.** After an update, the same objects stay selected and expanded; a removed object is no longer selected.

**Scenarios.** Covered by `SEL-02.a` and `SEL-02.b`.

## UPD-03: Tools update or close on change or removal (M)

**Behaviour.** A tool whose method or class is recompiled elsewhere shows the new version; when it is removed, its tab closes, unless it has unaccepted edits; an editor with unaccepted edits is marked in conflict.

**Scenarios.** Covered by `TAB-05.a`, `TAB-05.b`, `TAB-05.c`, `TAB-06.a` and `EDT-13.a`.

## UPD-04: Inheritance hints follow the hierarchy (P)

**Behaviour.** The override arrows of the method pane (DEC-07) change when a method is added or removed higher or lower in the hierarchy, and when a class gets another superclass.

**How to trigger.** Add, in a superclass, a method that the selected class defines; remove it; change the superclass of the selected class.

**Code.** `ClyInheritanceAnalysisEnvironmentPlugin>>processMethodChange:` (announces `ClyOverriddenMethodChanged` or `ClyOverridingMethodsChanged`), `processClassDefinitionChange:` (`ClyOverriddenSuperclassesChanged` when the superclass changed; the first of the two definition changes is skipped), `processClassRemoval:`, `processFullClassChange:`; they go through `environment systemChanged:`, so the panes update as in UPD-01.

**Edge cases.** A method added to a class without subclasses (no announcement); a class moved under another superclass that defines the same method.

**Existing tests.** None in the browser.

**Scenarios.**
- `UPD-04.a` Given class `B` subclass of `A`, `B>>m` selected and `A` without `m`, when `A>>m` is added elsewhere, then `B>>m` shows the up arrow (DEC-07).
- `UPD-04.b` Given `A>>m` and `B>>m`, `B` selected, when `A>>m` is removed elsewhere, then `B>>m` no longer shows the up arrow.
- `UPD-04.c` Given `A>>m` and `B>>m`, `B` selected, when `B` becomes a subclass of `Object`, then `B>>m` no longer shows the up arrow.

**Manual check.** None.

## UPD-05: Package removed while shown (P)

**Behaviour.** When the selected package is removed, it leaves the package pane, its classes and tools are gone, and the window title becomes "Current image".

**How to trigger.** Select a package, remove it from another browser or with Remove (⌘X).

**Code.** `SycRemovePackageCommand`; the update of UPD-01; the title from the browser state.

**Edge cases.** A class editor of the package with unaccepted edits (stays, TAB-05.c); the package of a class selected in hierarchy mode.

**Existing tests.** `ClyBrowserToolValidityTest>>testWindowLabelIsUpdatedAfterPackageRemoval`.

**Scenarios.**
- `UPD-05.a` Given package `P` selected, when `P` is removed, then the package pane no longer lists it and the window title is "Current image".

**Manual check.** None.
