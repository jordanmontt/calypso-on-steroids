# SET: settings

Status: **reviewed** 2026-12-01 (SET-04 checked 2026-12-02). Code read on Pharo 15 (sources `b7a73b3`), 2026-12-01.

The settings of the group Code Browsing ▸ Calypso Browser, in the Settings browser. Each is declared by a `<systemsettings>` method and kept on the class side of the class that reads it, so it applies to every browser, and to a new browser or editor, not to the open ones (except SET-05, which changes a shared hierarchy).

- The group: `ClyFullBrowserMorph class>>settingsGroupOn:` (`#Calypso`, label "Calypso Browser", parent `#codeBrowsing`); the other settings name it as `parentName: #Calypso`.
- The Spec browser reads the same settings, so a user's choices carry over; whether it shows them under its own group is to decide when it gets its own setting to become the default browser (ENT-01, plan Phase 5).

## SET-01: Project view by default (P)

**Behaviour.** "Should display project view by default" (default: off). On, a new browser opens with the project view (the baselines of the image, each opening on its packages); off, with the list of all packages.

**How to trigger.** Settings ▸ Code Browsing ▸ Calypso Browser, then open a browser.

**Code.** `ClyFullBrowserMorph class>>settingsGroupOn:` (`shouldDisplayProjectView`), read by `ClyFullBrowserMorph>>prepareInitialState` (`switchToProjects` or `switchToPackages`).

**Edge cases.** A browser opened on a class (`openOnClass:`) with the setting on.

**Existing tests.** None.

**Scenarios.**
- `SET-01.a` Given the setting on, when I open a browser, then the package pane shows the projects.
- `SET-01.b` Given the setting off, when I open a browser, then the package pane shows the packages.

**Manual check.** None.

## SET-02: Navigation history class (dropped)

**Behaviour.** "Navigation History" picks the class of the history among `ClyNavigationHistory` and its subclasses.

**Code.** `ClyBrowserMorph class>>settingsNavigationHistoryOn:`, read by `ClyBrowserMorph>>initialize`.

**Notes.** Dropped with HIS-05 (D-06, 2026-11-24): `ClyNavigationHistory` has no subclass, so the setting offers one choice.

## SET-03: Line numbers for all browsers (P)

**Behaviour.** "Show lines numbers for all browsers" (default: off). On, every new method editor shows line numbers; each editor can still switch them with its "Line numbers" checkbox (EDT-08), and a rebuilt editor goes back to the setting.

**How to trigger.** Settings ▸ Code Browsing ▸ Calypso Browser, then select a method.

**Code.** `ClyTextLineNumbersSwitchMorph class>>settingsOn:` (`showLineNumbers`), read by `ClyTextLineNumbersSwitchMorph>>isRuleActive`.

**Edge cases.** The setting changed while an editor is open.

**Existing tests.** None.

**Scenarios.**
- `SET-03.a` Given the setting on, when I select a method, then its editor shows line numbers and "Line numbers" is ticked.

The checkbox itself is `EDT-08.b`.

**Manual check.** None.

**Notes.** `SpCodePresenter` has a `showLineNumbers` of its own, not this setting. Which one the Spec browser's editor follows is to settle in EDT, with the shared method editor (plan).

## SET-04: Drag-and-drop expansion delay (P)

**Behaviour.** "DragAndDrop delay (ms)" (default: 1500). While dragging, a collapsed item hovered that long expands, so the drop can reach its children (PKG-07).

**Code.** `ClyQueryViewMorph class>>settingsDragAndDropDelayOn:` (`dragAndDropDelay`, `defaultDragAndDropDelay`), read by `ClyQueryViewMorph>>hasUserBeenFocusingOnItem:`.

**Existing tests.** `ClyQueryViewMorphShouldExpandTest`.

**Scenarios.** None: the expansion is checked by hand with PKG-07 (T-09).

**Manual check.** With the delay set to 3000, drag a class over a collapsed package: it expands after about three seconds, not one and a half. Checked 2026-12-02.

**Notes.** The delay is in milliseconds, compared with `Time microsecondsSince:` (`* 1000`).

## SET-05: Order of the hierarchy in Vars mode and inherited methods (P)

**Behaviour.** Two settings, both on by default:
- "Show variables in standard hierarchical order?": in Vars mode (MGP-05), the classes defining variables are listed from the superclass down; off, from the class up.
- "Show method visibility classes in standard hierarchical order?": the classes of inherited methods (MGP-03) are listed from the superclass down; off, from the class up.

**Code.** `ClySubclassHierarchy class>>settingsOn:`; `isDefaultHierarchyForVariables:` and `isDefaultHierarchyForMethodVisibility:` invert the shared hierarchy when the value differs (`invertVariableHierarchy`, `invertMethodVisibilityHierarchy`); `hierarchyForVariables`, `hierarchyForMethodVisibility`.

**Edge cases.** The order inverted with the command of MGP-11 then the setting changed: both write the same state.

**Existing tests.** None.

**Scenarios.**
- `SET-05.a` Given class `B` subclass of `A`, both with instance variables, and the variables setting off, when I select `B` in Vars mode, then `B` is listed before `A`.
- `SET-05.b` Given the same classes and the setting on, then `A` is listed before `B`.

**Manual check.** None.

**Notes.** The setting and the invert command of MGP-11 change the same class-side state, `ClySubclassHierarchy hierarchyForVariables`; MGP-11's bug B-09 (inverting twice does not restore the order) therefore also touches the setting. Each test must restore the setting it changes.
