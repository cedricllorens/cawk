# cawk agent instructions

Read [CLAUDE.md](CLAUDE.md) first: it holds the technical reference (architecture, commands, formats) of the repository.

The **development rules** (how to work safely and consistently on cawk, git workflow, code style, testing and documentation practices) are in [CAWK_CODE_RULES.md](docs/CAWK_CODE_RULES.md).

@docs/CAWK_CODE_RULES.md

When you write a test, also write its test environment: two configurations with fake data in `confs/repo/confs.<supplier>/`, one that fails the test and one that passes it (see [CAWK_WRITING_TESTS.md](docs/CAWK_WRITING_TESTS.md)).

