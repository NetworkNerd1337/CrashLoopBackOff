# Contributing to CrashLoopBackOff

Found a mistake, a command that failed, or a confusing explanation?
Open an issue — that is how the labs get better.

## Issues

- Say which lab and which step you were on, what you ran, what you
  expected, and what actually happened. Paste the exact output.
- Say what you are running on: operating system, Docker version,
  kind version, kubectl version. `bash labs/00-setup/check-env.sh`
  prints most of this.
- If a manifest is wrong, say which file and which line. If a
  version has moved on (a new kind release, a new kubectl), say
  which version you used.

## Pull requests

- Keep the change small and focused: one lab, one fix, one idea.
- Every lab README must stay complete and teach the concept, not
  just list commands. If you change a step, update the expected
  output and the "Check your work" section to match.
- Every Kubernetes manifest must be valid YAML with correct
  `apiVersion` and `kind` for Kubernetes v1.37. Run the repo's CI
  checks locally before opening the pull request (see below).
- Do not add placeholders, unfinished markers, or filler text. Do not add
  attribution to any AI tool in any file or commit message.

## Checks to run before a pull request

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
python3 -m pytest app/tests -v
```

And the manifest validation (needs kubeconform — see
VERIFICATION.md for how it is installed):

```bash
find labs -name '*.yaml' -not -path 'labs/00-setup/*' -print0 \
  | xargs -0 kubeconform -kubernetes-version 1.37.0 -strict -output text
```

kubeconform is the schema validator, deliberately: `kubectl
apply --dry-run=client` cannot run without a cluster at all — it
fetches the server's API group list and OpenAPI schema even for a
client-side dry run. kubeconform validates against the published
Kubernetes 1.37 JSON schemas instead, so it needs no cluster and
no Docker.

The GitHub Actions workflow (`.github/workflows/ci.yml`) runs the
full set on every push and pull request.

## Safety

Never paste credentials, tokens, private keys, account names, real
public IP addresses, or real hostnames into an issue or a pull
request. The labs use only local, fictional machines — keep it that
way.
