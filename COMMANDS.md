# Ledger CI — Student 231008974 (high_value_limit = 700)

Replace GH_USER with your GitHub username everywhere.
The zip already contains the FINAL files. Unzip it somewhere (e.g. ~/final-files), then follow the steps in order.

## Step 0 — On GitHub (browser)
Create a new PUBLIC repo named `ledger-ci-231008974`, no README.

## Step 1 — Dummy CI on main
```bash
mkdir -p ~/ledger-ci-231008974/.github/workflows
cd ~/ledger-ci-231008974
git init -b main

cat << 'EOF' > .gitignore
REPORT.md
.~lock.*
*.tmp
EOF

cat << 'EOF' > .github/workflows/ci.yml
name: Payment Ledger CI

on:
  push:
    branches:
      - main
  pull_request:
    branches:
      - main

jobs:
  ledger-ci-gate:
    runs-on: ubuntu-latest

    steps:
      - name: Checkout repository
        uses: actions/checkout@v7

      - name: Register CI gate
        run: echo "CI gate registered!"
EOF

git add .
git commit -m "Bootstrap repository and register ledger-ci-gate"
git remote add origin https://github.com/GH_USER/ledger-ci-231008974.git
git push -u origin main
```
Wait for the green check in the Actions tab.

## Step 1C — Ruleset (browser)
Settings -> Rulesets -> New ruleset -> New branch ruleset
- Name: Protect Main, Enforcement: Active
- Add target -> Include default branch
- Require a pull request before merging (approvals = 0)
- Require status checks to pass + Require branches to be up to date -> Add checks -> ledger-ci-gate
- Create

## Step 2-4 — Branch 1 (copy my final files in)
```bash
cd ~/ledger-ci-231008974
git checkout -b feature/build-pipeline
cp -r ~/final-files/ledger-ci-231008974/{batches,scripts,tests} .
cp ~/final-files/ledger-ci-231008974/.github/workflows/ci.yml .github/workflows/ci.yml
chmod +x scripts/*.sh

diff -u <(./scripts/generate_ledger.sh tests/sample_batches) tests/expected_output.txt && echo "DIFF PASSED!"
./scripts/check_ledger.sh

git add .
git commit -m "Implement ledger report generator, CI quality gate, and workflow"
git push -u origin feature/build-pipeline
```
Browser: open PR #1 (feature/build-pipeline -> main), wait for green, check Job Summary + artifact, Merge.

## Step 5 — PR #2 (red then green)
```bash
git checkout main
git pull origin main
git checkout -b feature/test-ci-gate

echo 'CARD_NUMBER=4111-2222-3333-4444' >> scripts/generate_ledger.sh
echo 'TX9999,travel,INVALID_STATUS,NOT_A_NUM' >> batches/batch2.csv
git add batches/batch2.csv scripts/generate_ledger.sh
git commit -m "Test CI gate with intentional secret leak and bad CSV row"
git push -u origin feature/test-ci-gate
```
Browser: open PR #2, confirm RED and Merge blocked.

```bash
git checkout main -- batches/batch2.csv scripts/generate_ledger.sh
echo "TX2006,software,APPROVED,990" >> batches/batch2.csv
git add batches/batch2.csv scripts/generate_ledger.sh
git commit -m "Fix secret leak, remove bad row, and add valid TX2006"
git push
```
Browser: PR #2 turns GREEN, click Merge.

## Submit
https://github.com/GH_USER/ledger-ci-231008974

## If git push asks for a password
GitHub no longer accepts account passwords. Use `gh auth login`, or a Personal Access Token as the password.
If the executable bit is lost (Windows), run: `git update-index --chmod=+x scripts/*.sh`
