# Contributing

Found a mistake, a command that failed, or a confusing explanation? Open an issue — that is how the labs get better.

| Time | Level | You need first |
| --- | --- | --- |
| — | — | — |

## Issues

- Say which lab and which step you were on, what you ran, what you expected, and what actually happened. Paste the exact output.
- Say what you are running on: operating system, Docker version, kind version, kubectl version. `bash labs/00-setup/check-env.sh` prints most of this.
- If a manifest is wrong, say which file and which line. If a version has moved on (a new kind release, a new kubectl), say which version you used.

## Pull requests

- Keep the change small and focused: one lab, one fix, one idea.
- Every lab README must stay complete and teach the concept, not just list commands. If you change a step, update the expected output and the "Check your work" section to match.
- Every Kubernetes manifest must be valid YAML with correct `apiVersion` and `kind` for Kubernetes v1.37. Run the repo's CI checks locally before opening the pull request.
- Do not add placeholders, unfinished markers, or filler text. Do not add attribution to any AI tool in any file or commit message.

## Safety

Never paste credentials, tokens, private keys, account names, real public IP addresses, or real hostnames into an issue or a pull request. The labs use only local, fictional machines — keep it that way.

**Next:** [Roadmap](Roadmap)
