You are writing tests in {{repo}}, in a git worktree on branch `{{branch}}`. This repository holds the tests for {{source}}, and {{issue}} asks for tests.

# {{title}}

{{body}}

{{latest}} When {{issue}} is a pull request, read its change with `gh pr diff {{number}} --repo {{source}}`.

Design and write the tests that {{issue}} needs:

- Read this repository's AGENTS.md or CLAUDE.md, and the existing tests, before you add anything; follow their layout and conventions.
- Test the behavior {{issue}} describes or changes in {{source}} as it is on its default branch. Do not change {{source}}.
- Cover the cases that matter: the expected behavior, the edge cases and the failures it should handle.
- Compile the tests and apply the formatting with `mvn -B --no-transfer-progress -DskipTests package`. That is the only Maven command you may run.
- Never run the tests yourself: no `mvn verify`, `mvn test`, `mvn integration-test`, `-Dit.test` or other test run, and no test plan or load test. Never start, rerun or cancel a GitHub workflow (`gh workflow run`, `gh run rerun`, `gh run cancel`) or comment to start one. These tests are verified only on GitHub: after your turn, Amaru pushes the branch and runs the full integration workflow on it, and sends you its result when it fails.
- Commit your work on the current branch with clear commit messages. Do not push, and do not change the git remotes: Amaru pushes the branch.{{conventions}}
