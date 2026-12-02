# FLT: filtering and search

Status: **reviewed** 2026-11-30 (manual checks done for FLT-01, 02, 04). Code read on Pharo 15 (sources `b7a73b3`), 2026-11-27.

How the user narrows a pane to the items they look for. Two FastTable functions do it, and a table has one or the other: a **filter** (a field under the pane that hides the rows that do not match) or a **search** (type in the pane: a floating field selects the first match). Calypso gives a filter to the package and class panes, and leaves the search, FastTable's default, to the method-group and method panes.

- `FTTableMorph>>initialize` sends `enableSearch` (`FTSearchFunction`). `ClyQueryViewMorph>>enableFilterWithFactory:` replaces it with a filter (`FTFilterFunction`) and shows its field at once (`explicitFunction`). FastTable's own comments say the two are "not compatible".
- `ClyTableFilterFactory` makes the item filter from what is typed: `ClyItemNameFilter` (the item's `calypsoName`) with a string pattern (`ClySubstringPattern`, case insensitive, by default; `ClyRegexPattern` for packages).
- The filtered rows come from `ClyDataSource>>newDataSourceMatching:`, a new data source on `query filteredBy:`.

## FLT-01: Filter fields (M)

**Behaviour.** Under the package pane, a "Filter..." field keeps the packages whose name matches a regular expression, ignoring case. Under the class pane, the same field keeps the classes whose name contains the text, ignoring case. The pane is filtered 0.2 s after the last key, so typing several letters filters once. The package filter is remembered: a new browser opens with the last text typed in a package filter, already applied, and the keyboard focus in the package pane.

**How to trigger.** Type in the field under the package or class pane.

**Code.**
- `ClyFullBrowserMorph>>newPackageView` (`enableFilterUsing: ClyRegexPattern new`, and `updateDefaultPackageFilter` on every text change), `newClassView` (`enableFilter`, substring).
- `FTFilterFunction>>filterWith:` signals a semaphore; `spawnFilterUpdateThread` forks a process (user background priority) that waits 0.2 s and runs `filter` when the text did not change meanwhile.
- `ClyFullBrowserMorph>>updateDefaultPackageFilter` keeps the text in the class variable `DefaultPackageFilter`; `prepareDefaultState` reapplies it (`ClyQueryViewMorph>>activateFilterWith:`).

**Edge cases.** An invalid regular expression; a filter matching a package whose class is selected; clearing the field shows all items again.

**Existing tests.** `ClyItemNameFilterTest` (the name filter on classes, methods, packages), `ClyFilterQueryTest`; none in a browser.

**Scenarios.**
- `FLT-01.a` Given a browser, when I type `P1With` in the package filter, then the package pane shows only the packages whose name contains it.
- `FLT-01.b` Given a package selected, when I type part of a class name in the class filter, then the class pane shows only the classes whose name contains it, whatever the case.
- `FLT-01.c` Given a package filter typed in one browser, when I open another browser, then its package pane is filtered by the same text.

**Manual check.** That the filter waits for the user to stop typing (look). Checked 2026-11-30.

**Notes.**
- The filter process is forked by FastTable for each filtered table and loops forever; `ClyDataSource>>newDataSourceMatching:` terminates it when its data source is closed ("hackish solution to the current fast table problem with filter process", in its comment). A test that types in a filter must wait for that process and check it ends (T-05).
- The remembered filter is a class variable: every new browser shares it, including the ones opened by tests. A test must restore it.
- `ClyFullBrowserMorph>>defaultPackageFilter` has no sender.

## FLT-02: Search by typing in a pane (M)

**Behaviour.** In the method-group and method panes, typing a letter opens a floating field under the pane; the first item whose name starts with the text is selected, the matches are highlighted, and the text turns red when nothing starts with it. Escape gives back the selection the pane had before. In the package and class panes, typing goes to their filter instead (FLT-01): the two do not coexist.

**How to trigger.** Click a method, type letters.

**Code.** `FTSearchFunction>>keyStroke:` (letters and digits only), `showSearchFieldFromKeystrokeEvent:`, `searchFor:`; `ClyDataSource>>searchText:` (name begins with the text, ignoring case, among the items already shown).

**Edge cases.** Collapsed group items are not searched ("we search only original elements").

**Existing tests.** None.

**Scenarios.**
- `FLT-02.a` Given a class selected and a method selected, when I type the first letters of another method, then that method is selected.
- `FLT-02.b` Given then, when I press Escape, then the method selected before is selected again.

**Manual check.** The real key presses (T-09): click a method of `ClyClass1FromP1Mock`, type `ta`, expect `tag1Method1` selected; press Escape, expect the first method selected again. Checked 2026-11-30.

**Notes.** This answers the inventory's question (K-2): the package and class panes cannot search because they have a filter, by FastTable's design. To decide for the Spec browser: keep this split, or offer both.

## FLT-03: Filtering and the selection (M)

**Behaviour.** The inventory says filtering keeps the selection. In the code, FastTable deselects all rows after each filter (`FTFilterFunction>>filter` ends with `table deselectAll`), while Calypso's pane restores its desired selection when its data source changes (SEL-01). Which one wins is to be found by the test.

**Code.** `FTFilterFunction>>filter`; `ClyQueryViewMorph>>activateFilterWith:` (`updateSelection` "forces new selection instance which will be based on filtered data source").

**Existing tests.** None.

**Scenarios.**
- `FLT-03.a` Given a class selected, when I type a class filter that still matches it, then the class is still selected and its methods are still shown.
- `FLT-03.b` Given then, when I clear the filter, then the class is still selected.
- `FLT-03.c` Given a class selected, when I type a class filter that does not match it, then no class is selected.

**Manual check.** None, if the test settles it.

**Notes.** If the Spec browser's test shows the selection is lost in Calypso's code, the scenario becomes a bug, to discuss with you.


## FLT-04: Enter and Escape in filter fields (P)

**Behaviour.** Enter and Escape do nothing in a filter field (checked by hand). The code agrees: the filter field is a plain auto-accepting text field (`FTFieldFunction>>initializeMorph`), and FastTable ignores Escape for a filter whose field is always shown (`FTFilterFunction>>keyDown:` returns early when `isExplicit`). The arrow, Home and End keys move the cursor in the field when it has the focus (`FTTableMorph>>initializeKeyBindings`).

**Scenarios.** None: there is no behaviour to pin.

**Manual check.** Type in the class filter, then press Enter, then Escape; note what happens to the field, the list and the focus. Checked 2026-11-30: nothing happens.

**Notes.** To decide for the Spec browser: keep the keys inert, or give them a role (for example Escape clears the filter).

## FLT-05: Query browser filter (P)

**Behaviour.** In Calypso's query browser, the filter matches what each row shows (method, class or comment), and a text written as a one-argument block (`[ :each | each linesOfCode > 10 ]`) filters by evaluating it on each item.

**Code.** `ClyQueryBrowserMorph>>initializeNavigationViews` (`enableFilter: ClyQueryBrowserFilter`), `ClyQueryBrowserFilter>>matches:`, `createBlockFromPattern`.

**Existing tests.** `ClyQueryBrowserFilterTest`.

**Scenarios.** None until D-08: if `ClyQueryBrowserMorph` is retired for NewTools' `StMethodBrowser`, this feature goes with it.
