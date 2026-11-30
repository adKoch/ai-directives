# Test support

What every test file of the library sources, whatever area it tests.

| Tool | Expresses |
|---|---|
| `testing.sh` | a test file: `test_` functions under a `# catches:` line, `assert_prints <expected> <command>` (never `assert_… "$(command)"`, which the lint refuses: it passes when the command fails but prints the expected value), `assert_equal`, `assert_same_content`, `assert_starts_with_content`, `fail`, `skip_test <reason>` (for a test that cannot check what it is for where it runs, as one that needs a permission root ignores: it is shown and counted as skipped, never as passed; call it from the test itself, not inside `$(…)` or a pipeline), an empty folder per test under `.cache/tests/` |
