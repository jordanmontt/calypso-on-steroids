# Upstream tracker

Every issue and pull request we open in another repository, with the step it blocks. You open them from your accounts after reviewing them (see the working process in [coding-guidelines.md](coding-guidelines.md#working-process)).

| What | Repository | Link | Status | Blocks |
|---|---|---|---|---|
| B-04: "Browse test class" on an empty selection | pharo-project/pharo | [#20401](https://github.com/pharo-project/pharo/pull/20401) | merged 2026-12-07 (`1175633`) | 4.1 |
| B-05: Find class lists the classes of the selected packages | pharo-project/pharo | [#20402](https://github.com/pharo-project/pharo/pull/20402) | merged 2026-12-07 (`39a23d8`) | 4.9 |
| B-08: run every case of a parametrized test method | pharo-project/pharo | [#20404](https://github.com/pharo-project/pharo/pull/20404) | open | 4.3 |
| B-08 in the method browser | pharo-spec/NewTools | issue [#1611](https://github.com/pharo-spec/NewTools/issues/1611), PR [#1612](https://github.com/pharo-spec/NewTools/pull/1612) | open; merge it only after Pharo #20404 | nothing |
| B-02 in the Scopes tool | pharo-spec/NewTools | [#1607](https://github.com/pharo-spec/NewTools/pull/1607) | merged 2026-12-07 (`83b2964`) | nothing |
| B-10, B-11: several method shortcuts cannot be typed | pharo-project/pharo | issue [#20412](https://github.com/pharo-project/pharo/issues/20412) | open, the maintainers choose the solution | 4.1 |
| Rename `executeRefactoring`: most commands are not refactorings | pharo-project/pharo | issue [#20458](https://github.com/pharo-project/pharo/issues/20458) | open | nothing |
| Remove the Morphic dependency of the commands that run tests | pharo-project/pharo | issue [#20459](https://github.com/pharo-project/pharo/issues/20459) | open | nothing |

Status: **planned**, **open**, **merged** (with the merge commit, then the Pharo build that contains it once the image is rebuilt), **closed**. A merged entry stays until the image recipe uses a build that contains it.
