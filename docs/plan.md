# Plan: Calypso in Spec

**Goal:** replace the Morphic UI of Calypso (the system browser; the query browser is already mostly replaced by NewTools' `StMethodBrowser`, see decision D-08) with a Spec UI, keeping every feature, without changing the model except through agreed refactorings merged in Pharo. **Sub-goal:** improve Spec where it cannot host Calypso. In particular, Pharo gets one code editor everywhere, in three layers *(decided 2026-11-24)*: what any code needs goes into `SpCodePresenter` upstream; what any tool editing a method needs (Calypso, `StMethodBrowser`, the debugger: protocol and extension, breakpoints, critiques, edit conflict) goes into one shared method editor built on it, upstream in NewTools; only what depends on the browser's selection (e.g. "Expand class definition", method creation) stays in Calypso. The [EDT sheet](features/sheets/EDT.md) says where each editor feature goes.

This is a living plan. It is complete in scope (it covers every requirement of the project brief, listed at the end with where each is handled), but its details will change as spikes answer questions and as bugs appear. Update it in the same PR as the change that makes it wrong.

Related documents:

| Document | Content |
|---|---|
| [features/README.md](features/README.md) | The feature inventory (142 features, IDs used everywhere, 93 checked by clicking) |
| [features/walkthrough.md](features/walkthrough.md) | Guided tour of the real browser with screenshots, hidden behaviours and bugs found |
| [features/command-catalogue.md](features/command-catalogue.md) | All 398 command/tab/decorator declarations, generated |
| [calypso-architecture.md](calypso-architecture.md) | How Calypso works: layers, model, the life of a click, commands, tools, updates |
| [before-coding.md](before-coding.md) | The detailed preparation plan (Phases 0 and 1) and the ready-to-code gate |
| [spec-gaps.md](spec-gaps.md) | What Spec lacks, spikes, upstream PR candidates |
| [pain-points.md](pain-points.md) | What is hard in Calypso today, and the Calypso refactorings R-01..R-05 |
| [testing-plan.md](testing-plan.md) | TDD, five test layers, two drivers, parity check, manual checks, validation workflow |
| [coding-guidelines.md](coding-guidelines.md) | Rules every PR follows |

## Starting point (measured on 2026-11-16, Pharo 15 build 126)

- Calypso's commands are already Commander2 commands declared as data (`<calypsoCommands>`), UI-independent, documented. Spec renders Commander2 command groups. **This removes the largest risk of the project.**
- The model packages have no Morphic code. The UI coupling is in: the browser morphs (navigation rules inside views), `ClyQueryViewMorph` (selection rules), 47 decoration methods writing into Morphic cells, 6 command methods building widgets, and the tools (tabs), which are morphs, some from other projects.
- Calypso already embeds Spec: its notebook is a subclass of Spec's notebook morph, and its page header is a Spec presenter.
- Calypso's UI test suites pass (159 tests, 1 skipped).
- **Senders, implementors and references already open `StMethodBrowser`** (NewTools, Spec), not `ClyQueryBrowserMorph`. The old route to Calypso's query browser is broken (bug B-02). The query browser is therefore mostly out of scope (D-08).
- Dialogs used by Calypso (find class, choose package, confirmations) are already Spec.
- Using the browser revealed bugs of today's Calypso (B-01..B-12, see the walkthrough). They become acceptance scenarios of the Spec browser; those in code the Spec browser reuses are also fixed by small Pharo PRs (E1).

## Strategy

One track: a new Spec browser, grown PR by PR. Spec is not embedded in the Morphic browser (decision D-10).

**Grow a new Spec browser.** A Spec shell (window, panes, toolbar, notebook, status bars) with its own Spec tools (editors, diff, comment), using the same model and command registry, and hosting the remaining Morphic tools (from other projects) through `SpMorphPresenter`. It starts as a minimal read-only browser and gains features PR by PR, each with its acceptance scenarios, until parity.

**No Spec inside the Morphic browser** (decision D-10, 2026-12-02). The first plan had a second track: replace Morphic tabs by Spec tools inside today's browser, through a bridge tool morph behind an experimental setting, to give usable pieces early, and maybe embed panes the same way (D-02). It is removed: after talking with the Pharo maintainers, we spend no effort on code that is thrown away with the Morphic Calypso, and the bridge, its setting and its tests would be. The Spec tools it would have hosted are built directly in the Spec browser (Phase 4).

**Upstream first.** Calypso changes go to `pharo-project/pharo`, Spec changes to `pharo-spec/Spec`. Each upstream change is analysed in a short design note, merged, and only then used here. This repository never contains a modified copy of their code.

## Target architecture

```
                       ┌──────────────────────── Calypso (unchanged API) ─────────────────────────┐
                       │ Calypso-NavigationModel / Calypso-SystemQueries (queries, scopes, items)  │
                       │ Calypso-Commands (ClyCommandRegistry, ClyCommandMap, ClyToolContext)       │
                       │ + browser navigation model (R-01), selection rules (R-02),                 │
                       │   decoration descriptions (R-03), presentation hints (R-04),               │
                       │   tool lifecycle contract (R-05)                                           │
                       └──────────────▲───────────────────────────────▲───────────────────────────┘
                                      │                               │
             Morphic UI (today, shrinking)                 Spec UI (this project)
             Calypso-Browser, -FullBrowser...               Calypso-Spec-Core      command rendering (menus, toolbar,
                                                                                    keys, table icons, DnD), decoration
                                                                                    rendering, tool contract, application
                                                            Calypso-Spec-Panes     query view presenter (tree), filter
                                                            Calypso-Spec-Tools     editors, diff, comment, setUp
                                                            Calypso-Spec-FullBrowser / -QueryBrowser   shells
                                                            Calypso-Spec-Bridge    Morphic-in-Spec (tools of other projects)
                                                                                   (deleted at the end)
```

- The Spec browser presenter implements the **browser protocol commands use** (the ~45 selectors measured, e.g. `selectClass:`, `switchToVariables`, `spawnBrowser:withState:`). This protocol is written down in `docs/design/browser-protocol.md` (Phase 0) and covered by a test that both browsers understand it.
- Contexts (`ClyFullBrowserClassContext`...) are created through `<calypsoSelectionContext>` declarations for the Spec browser class, so every command applies unchanged.
- Package and class naming are decision D-01 (proposal: packages `Calypso-Spec-*`, class prefix `ClySp`).

## Phases and pull requests

Sizes: **S** < 150 lines, **M** < 400, **L** must be split. "Usable" marks PRs after which you can try something new in the image. Every PR lists its feature IDs and acceptance scenarios, see [coding-guidelines.md](coding-guidelines.md).

### Phases 0 and 1 — Preparation (no browser code yet)

Detailed step by step in **[before-coding.md](before-coding.md)** (why, what, output, done-when, effort, your role for each step, and the ready-to-code gate). Summary:

| Stage | Steps | Main outputs |
|---|---|---|
| A — Agree | A1 review and commit the docs (PR 0.1) and run 8 manual keyboard/drag checks; A2 decisions; A3 working process | Agreed docs, decisions, working process, `upstream.md` (done) |
| B — Infrastructure | B1 baseline + rebuild recipe (PR 0.2); B2 CI; B3 driver spike S-5 (PR 0.3); B4 inventory tooling and progress board (PR 0.4) | Reproducible image, CI, drivers proven, catalogue checked in the build and weekly |
| C — Specify | C1 feature sheets per area, with scenarios (PRs 0.6a–h); C2 Morphic driver + first scenarios (PR 0.7, closed with SEL/HIS/TAB); C3 command placement: the registry compared once with the Morphic browser | Reviewed scenarios, a frozen safety net on today's browser |
| D — Unknowns | D1 spikes S-1..S-4; D2 design notes: architecture, browser protocol, R-01..R-05, query browser | Spike notes, approved designs, D-08 decided |
| E — Upstream first | E1 PRs for the bugs in shared code (B-04, B-05, B-08) and the Scopes tool (B-02), done; E2 Spec issues for the confirmed gaps (fixed iteratively, when a step needs them) | Bug PRs and Spec issues open |

Estimated 6–7 weeks for one developer, less in parallel.

### Phase 2 — removed (D-10)

Spec tools inside the Morphic browser, through a bridge, as first deliverables. Removed on 2026-12-02 (D-10): the bridge would be thrown away with the Morphic Calypso. Its tools are steps 4.5a–4.5h of Phase 4; its tool base is part of 4.5 and R-05.

### Phase 3 — Calypso refactorings (PRs to Pharo)

Each starts with a design note (`docs/design/R-0x.md`) agreed with you, then small PRs to `pharo-project/pharo`, each keeping the Morphic browser and its tests green (and the frozen Morphic acceptance scenarios of 0.7). Each PR brings tests on the Calypso code it changes, in Calypso's test packages (T-11). Order follows the needs of Phase 4.

| Ref | Refactoring | Needed by |
|---|---|---|
| R-02 | Selection rules (desired/symbolic, silent, highlight) out of `ClyQueryViewMorph` | 4.2 |
| R-03 | Decorations as descriptions (per family: groups and visibility levels, methods, classes, packages/projects, plugins) | 4.3 |
| R-04 | Presentation hints instead of widget-building in commands | 4.6 |
| R-05 | Tool lifecycle contract independent of `ClyBrowserToolMorph` (the tool contract of the Spec browser, 4.5) | 4.7 |
| R-01 | Full-browser navigation rules out of `ClyFullBrowserMorph` into a navigation model | 4.4 |

R-02 and R-03 can start as soon as Phase 1 ends; they run in parallel with the first steps of Phase 4 that do not need them (4.1, the tools 4.5a–4.5h).

### Phase 4 — The Spec browser

Opened from its own menu entry "System Browser (Spec preview)" until parity. The tools 4.5a–4.5h need none of the Calypso refactorings: they are written and tested as presenters while R-01..R-03 are reviewed in Pharo, and join the notebook once 4.4 and 4.5 exist.

| PR | Content | Feature IDs | Size | Usable |
|---|---|---|---|---|
| 4.1 | Command rendering for Spec: context menu tree, shortcuts (dynamic dispatch), double click, from `ClyCommandRegistry` | CMD-01, -02, -05, -08 | M | — |
| 4.2 | Query view presenter: tree of a Calypso query result, lazy children, multi-selection, selection rules (R-02), filter (after G-09) | SEL-*, FLT-* | L → 2–3 PRs | — |
| 4.3 | Decoration rendering (R-03) incl. table icons and checkbox rows | DEC-*, CMD-04, MGP-03 | M | — |
| 4.4 | Full browser shell: four panes wired to the navigation model (R-01); packages, classes (flat/hierarchy), protocols, methods; read-only | PKG-01/02, CLS-01/04/05/06, MGP-01/02, MTH-01, SEL-05 | L → 3 PRs | **yes, read-only browsing** |
| 4.5 | Notebook of tools and the tool contract (lifecycle: `shouldBeActivatedInContext:`, `isSimilarTo:`, dirty state, `belongsToCurrentBrowserContext`, attach/detach; R-05); Morphic tools of other projects hosted (`SpMorphPresenter`); tab selection rules | TAB-01..14 | M | yes, with 4.5a |
| 4.5a | Method diff tool (`SpDiffPresenter`) | TAB-08 | S | yes |
| 4.5b | Class definition editor: show, accept (fluid and old style), accept a method source, dirty state, expand definition | EDT-04, EDT-15, TAB-04 | M | yes |
| 4.5c | Class creation and method creation editors | EDT-02, EDT-05 | M | yes |
| 4.5d | Protocol/extension editor status bar (with its checkbox) and editor switches (line numbers, wrap, format-as-read, cursor position) | EDT-03, EDT-08, TAB-12 | M | yes |
| 4.5e | Method editor: show, accept, cancel, dirty, edit conflicts, highlight on open, do-it bindings | EDT-01, EDT-13, EDT-14, EDT-16 | L → 2 PRs | **yes, editing** |
| 4.5f | Method editor: code navigation and source-code context menu/shortcuts (needs S-3 result) | EDT-09, CMD-01/02 in editors | M | yes |
| 4.5g | Test `setUp` editor | EDT-07 | S | yes |
| 4.5h | Left bar and debug point icons, critics panel (after the Spec PRs for G-17/G-18) | EDT-10..12 | L → 3 PRs | yes |
| 4.6 | Toolbar with mode switches (R-04): projects/scoped, hierarchy/traits, instance/class side, methods/vars | BRW-12, PKG-03, CLS-02/03, MGP-04/05 | M | yes |
| 4.7 | Navigation history, spawn, across-window history, window title, close with dirty tools | HIS-*, BRW-03..05 | M | yes |
| 4.8 | Drag and drop | CMD-06, PKG-07/08, MGP-08/09, MTH-07, CLS-10 | M | yes |
| 4.9 | Find class / find method dialogs | CLS-09, MTH-06 | M | yes |
| 4.10 | Query results: no port of `ClyQueryBrowserMorph` (D-08); the Spec browser opens `StMethodBrowser` like today, and its own class searches (QRY-02) show their results without `spawnQueryBrowserOn:` (B-02; the Scopes tool is fixed upstream in E1) | QRY-* | S | yes |
| 4.11 | Live update on system changes, async groups with activity indicator | UPD-*, MGP-02 | M | yes |
| 4.12 | Plugins, scoped mode, Ring environments, settings | BRW-08..10, SET-* | M | yes |

### Phase 5 — Parity and hardening

- All P-tier scenarios green on the Spec driver; the generated command-placement parity test green.
- Performance on large images (all packages, `Object` methods, senders of `#new`): budgets defined and measured.
- Keyboard-only use of every pane; theme switching; HiDPI.
- Daily use by a few volunteers; bug fixing.
- The Spec browser can be chosen as the default browser (setting).

### Phase 6 — Integration in Pharo

- Move the packages into the Pharo repository (or load them in the Pharo baseline), with their tests; the acceptance tests move with them (D-03).
- The docs are not shipped. A short archive is kept (the key decisions, the upstream PRs, the refactorings and why), and the rest of `docs/` is retired.
- Spec browser becomes the default; the Morphic UI is deprecated for one release, then removed together with the bridge package and `Commander-Calypso-Compatibility`.

### Phase 7 — Remove the code of the dropped features

Decided on 2026-12-03. The Calypso code of a dropped feature stays until the Spec browser is complete and tested, because the maintainers may ask for the feature back. Then small PRs to Pharo remove what is left, listed in the column "Calypso code to remove" of [Dropped features](features/README.md#dropped-features).

## Milestones (what you can test)

| Milestone | After | You get |
|---|---|---|
| M0 | 0.1 | This plan and the inventory to review |
| M1 | — | Removed with Phase 2 (D-10): the diff tool inside your normal Calypso |
| M2 | — | Removed with Phase 2 (D-10): editing in Spec inside your normal Calypso |
| M3 | 4.4 | A Spec browser you can navigate with |
| M4 | 4.12 | Spec full browser usable for daily work |
| M5 | Phase 5 | Parity, default browser |

## Decisions

| Id | Question | Proposal |
|---|---|---|
| D-01 | Package and class naming | **Decided (2026-11-23):** packages `Calypso-Spec-*`, class prefix `ClySp` |
| D-02 | Panes: embed in the Morphic browser too, or only in the new shell | **Decided (2026-11-19):** the cheapest option with the least throw-away code. Embedding exists only to ship small Spec pieces early; if spike S-1 shows that embedding a pane needs glue code, panes are not embedded and go only into the new shell. The main goal is a good Calypso in Spec. **Superseded (2026-12-02) by D-10:** nothing is embedded. |
| D-03 | Where acceptance tests live once in Pharo | **Decided (2026-11-19):** they are plain SUnit, so they move into Pharo with the code |
| D-04 | Write the Morphic driver to pin behaviour before refactoring Calypso | **Decided (2026-11-19):** yes, limited to SEL, HIS, TAB and the areas R-0x touch. **Revised (2026-12-02),** after talking with the Pharo maintainers: the Morphic driver is thrown away with the Morphic Calypso, so it stays as it is (SEL, HIS, TAB, frozen) and the effort goes to the Spec driver. A change to Calypso's code gets tests on that code only, in Calypso's test packages (T-11). Always TDD. |
| D-05 | Target Pharo version | **Decided (2026-11-19):** Pharo 15 |
| D-06 | Features we may drop | **Decided (2026-11-23):** drop BRW-06 (window groups) and CMD-11 (legacy class annotations); **(2026-11-24)** also SEL-07 (ensure a selection, unused in the full browser) and HIS-05 (pluggable history class, no alternative exists); **(2026-12-01)** also SET-02, the setting of HIS-05; **(2026-12-02)** also BRW-11 (focus between panes, never reached); **(2026-12-03)** also MGP-11 (invert hierarchy, with its bug B-09); **(2026-12-08)** also SET-05, the settings that do the same. The Calypso code of the dropped features stays until Phase 7. Listed in the inventory's [Dropped features](features/README.md#dropped-features) with what it takes to add them back. |
| D-07 | MVP scope (M tier) | **Decided (2026-11-23):** as marked in the inventory, plus BRW-10, PKG-09, PKG-10, TAB-13 and ENT-04 moved to M. |
| D-08 | `ClyQueryBrowserMorph`: port it, or retire it in favour of `StMethodBrowser` (already used for senders/implementors/references) | **Decided (2026-11-19):** retire it: route its remaining entry points to `StMethodBrowser`, port nothing |
| D-09 | Acceptance test framework | **Decided (2026-11-19):** SUnit with a browser driver (see [testing-plan.md](testing-plan.md)) |
| D-10 | Embed Spec in the Morphic browser (Track A, Phase 2) | **Decided (2026-12-02):** no. After talking with the Pharo maintainers, no effort goes into code thrown away with the Morphic Calypso; the bridge (`ClySpToolHostMorph`, the "Use Spec tools" setting, swapping Morphic tabs) would be. Phase 2 and milestones M1–M2 are removed; their Spec tools become steps 4.5a–4.5h; the first deliverable is M3. The brief's requirement "step by step, embedding Spec in Morphic" is withdrawn; spikes S-1 and S-4 no longer use a Morphic host. Kept: Morphic tools of other projects hosted in the Spec browser (`SpMorphPresenter`). |

## Risks

| Risk | Mitigation |
|---|---|
| The drivers cannot drive trees, menus or keys reliably | Spike S-5 first; logic tested through the registry; real key presses and drags checked by hand (T-09) |
| Upstream PRs (Spec, Pharo) take long to merge | Start them early (Phase 1), keep them small, keep a documented local workaround only while waiting |
| Calypso refactorings break the Morphic browser | Design notes first, tests on the changed code (T-11), Calypso suites, the frozen Morphic scenarios (0.7), small PRs |
| Performance of Spec trees on large results | Measure in S-1/S-2; lazy children and query cursors; budgets in Phase 5 |
| Morphic tools from other projects (BeautifulComments, DA, Roassal) | Host them through `SpMorphPresenter` until they are replaced by Spec presenters (P-05) |
| Scope creep (redesigning the browser) | Parity first; improvements are listed as separate, later proposals |
| Background processes, flaky UI tests | UI updates only on the UI thread; test helpers wait for quiescence; process-leak checks |

## Staying on track

Two tools, decided on 2026-11-19, keep the work understandable and verifiable:

- **[Feature sheets](features/sheets/README.md)**, one per area: the complete specification of every feature (behaviour, code entry points, edge cases, scenarios). You review each sheet before any code for that area; the agent works only from reviewed sheets.
- **The [progress board](progress.md)**, generated from the inventory and the sheets, and checked at every PR: per area and feature, the scenarios, those with a test, and the manual checks you did. Whether the tests pass on Spec is added with the Spec driver. It answers "where are we?" without trusting anyone's summary.

## Working agreement

1. Every change is a small PR, reviewed by you in the image before it is opened.
2. A PR states its feature IDs, scenarios, dependencies and how to try it.
3. Spec or Calypso problems are fixed upstream first; this repo never patches them.
4. A Calypso model change happens only through an agreed refactoring (R-0x), merged in Pharo first, with the Morphic browser still working.
5. The inventory, catalogue and this plan are updated in the PR that makes them out of date.

## Requirements of the brief and where they are handled

| Requirement | Where |
|---|---|
| Inventory of all features, with hidden ones (navigation, selection, checkboxes in lists) | `features/README.md` (SEL, HIS, TAB-03/04, MGP-03, EDT-03), `command-catalogue.md` |
| Acceptance tests for each feature (D-09); unit tests | `testing-plan.md`, PRs 0.3, 0.6, 0.7, every Phase 4 PR |
| What Spec is missing, and improving Spec upstream | `spec-gaps.md`, Phase 1, upstream PRs |
| Small, reviewable PRs, early usable deliverable | PR tables and sizes, milestones M3–M5 (M1–M2 removed, D-10) |
| Maintainable code | `coding-guidelines.md`, target architecture |
| Pain points | `pain-points.md` |
| Model untouched, or refactored separately and merged in Pharo first | `pain-points.md` R-01..R-05, Phase 3, working agreement 4 |
| Never patch Spec here | `spec-gaps.md` rule, guidelines rule 5 |
| Nothing breaks in Pharo | Experimental setting, Calypso suites and the tests we add to them (T-11), Phase 6 deprecation cycle |
