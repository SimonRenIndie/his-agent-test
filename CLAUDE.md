# his-agent-test

Test repository for the HIS agent pipeline. For issues that name it, it replaces the HIS repo's build and test rules; the his-pr-delivery branch and PR rules still apply as on his-project (branch `h<number>`, PR title `HIS-n: …`, the `Requested by:` line, taking over a PR someone else made), because this repository exists to test them.

- Code: POSIX shell scripts at the root (`greet.sh`, `count.sh`, `upper.sh`).
- Tests: `sh test.sh` (also run by CI). Add one check per acceptance criterion and name the AC in its `fail` message.
- No database, no Taskfile, no preview deploys.
