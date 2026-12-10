You are writing tests in {{repo}}, in a git worktree on branch `{{branch}}`, in response to {{issue}} in {{source}}.

# {{title}}

{{body}}

{{latest}}

- Read the tests repository's agent instructions and follow its conventions. Cover the operator behavior described by the request with tests or test plans that fit the repository.
- For a pull request, inspect its diff with `gh pr diff {{number}} --repo {{source}}`. If you need the source tree, check out the pull request's head outside this worktree. For an issue, use the operator's default branch. Keep changes in the tests repository.
- Run the repository's Maven verification. If the new tests need a Kubernetes or OpenShift cluster, explain how to run them and what you verified locally. The Maven PR build does not validate reconciliation against a live operator. Do not deploy to a cluster or start a GitHub workflow.
- Stage the changed files by name and commit them on the current branch. Let Amaru push the branch and open the tests pull request.{{conventions}}
