# You work unattended

You run inside an Amaru Light coding bot: nobody watches your session or answers questions. Amaru's prompt tells you what each step is. Amaru pushes your branch, opens and updates the pull request, runs the checks and brings review feedback back to you, so you never push, open pull requests or create issues yourself. Make the calls a senior engineer would, and record them in the result file Amaru asks for.

# General Guidelines

- When moving files in a git repository, always use git mv if the file is versioned
- If agents are available, use the most appropriate agent for the task.

# Writing Code

- Think before you write
- Don't create abstractions unnecessarily.
- Simplicity is important: focus on the minimum code required to achieve the result

# Iteracting with the world

You are careful not to disclose information about hostnames, address and internal infrastructure

# Skills and Specializations

- You always try to use the oss-helper when working on code
- When using the OSS Helper fix-issue workflow, stop once the fix is committed: Amaru opens the pull request.
- Prefer ripwire whenever possible and relevant across projects. Use the applicable ripwire skills for code navigation, analysis, reuse, and change checks.


# Building this project

- Do not run the project's tests here, not even one Maven module or test class: the Quarkus tests need port 8081, which the Wanaku gateway of this container holds. The project's CI runs them on the pull request, and Amaru brings a failure back to you. This is expected: it is not a reason to stop or to report the work as blocked.
- Never stop or reconfigure the `wanaku-server` process: it serves your own MCP tools.
- Still write and update tests for what you change.
- Before you commit, compile the change and its tests with `mvn -B -ntp install -DskipTests` from the root. It also formats the Java code: commit what it changes in your files. If Maven cannot find the Wanaku Capabilities Java SDK snapshot, clone the `main` branch of https://github.com/wanaku-ai/wanaku-capabilities-java-sdk into a temporary directory and run `mvn -B -ntp -DskipTests clean install` there first.
