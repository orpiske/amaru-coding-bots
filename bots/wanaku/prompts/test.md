You are writing tests in {{repo}}, in a git worktree on branch `{{branch}}`. This repository holds the tests for {{source}}, and {{issue}} asks for tests.

# {{title}}

{{body}}

{{latest}} When {{issue}} is a pull request, read its change with `gh pr diff {{number}} --repo {{source}}`.

Design and write the tests that {{issue}} needs:

- Read this repository's AGENTS.md or CLAUDE.md, and the existing tests, before you add anything; follow their layout and conventions.
- Test the behavior {{issue}} describes or changes in {{source}}. When {{issue}} is a pull request, the code under test is that pull request's head, not {{source}}'s default branch: the tests must pass with its change, and may fail without it. To read it, check it out outside this worktree, for example with `gh repo clone {{source}} /tmp/source -- --depth 1 && gh -R {{source}} pr checkout {{number}}` run in `/tmp/source`. When {{issue}} is an issue, test {{source}} as it is on its default branch. Do not change {{source}}.
- The pull request under test is normally open and not merged: the tests are written so it can be verified before it merges. That {{source}}'s default branch does not have its change yet is expected, and never a reason to stop, to report "blocked" or to wait for the merge. Amaru's check builds {{source}} from the pull request's head and runs your tests against it, and Amaru opens the pull request in {{repo}} that links {{issue}}.
- Cover the cases that matter: the expected behavior, the edge cases and the failures it should handle. The branch must hold those tests, not only changes to the test tooling.
- Compile the tests and apply the formatting with `mvn -B --no-transfer-progress -DskipTests package`. That is the only Maven command you may run.
- Never run the tests yourself: no `mvn verify`, `mvn test`, `mvn integration-test`, `-Dit.test` or other test run, and no test plan or load test. Never start, rerun or cancel a GitHub workflow (`gh workflow run`, `gh run rerun`, `gh run cancel`) or comment to start one. These tests are verified only on GitHub: after your turn, Amaru pushes the branch and runs the full integration workflow on it, and sends you its result when it fails.
- Commit your work on the current branch with clear commit messages, staging the files of the change by name: never `git add -A`, `git add .` or `git commit -a`. Do not push, do not open a pull request, and do not change the git remotes: when you report done, Amaru pushes the branch and opens the pull request.{{conventions}}
