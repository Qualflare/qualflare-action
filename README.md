# Upload Test Results to Qualflare (GitHub Action)

Upload your CI test results to [Qualflare](https://qualflare.com) in one step — AI failure analysis, history-based flaky-test detection, failure clustering, and release-risk scoring across **27 frameworks** (Playwright, Cypress, Jest, pytest, JUnit, and more), auto-detected.

Cleaner than scripting the CLI by hand: no `brew install`, no manual download.

## Usage

```yaml
- name: Run tests
  run: npx playwright test --reporter=junit
  continue-on-error: true

- name: Upload results to Qualflare
  uses: Qualflare/qualflare-action@v1
  with:
    token: ${{ secrets.QUALFLARE_TOKEN }}
    project: myapp
    results: test-results/*.xml
```

To stay on one `qf` release, set `version`:

```yaml
- name: Upload results to Qualflare
  uses: Qualflare/qualflare-action@v1
  with:
    token: ${{ secrets.QUALFLARE_TOKEN }}
    project: myapp
    results: test-results/*.xml
    version: "0.9.4"
```

## Results on the pull request

After each upload, the summary page of the workflow run shows a short report: the counts, the first 10 failed tests with their browsers, and a link to the launch in Qualflare.

To get the same report as a comment on the pull request, set `comment` and give the job the right to write it:

```yaml
jobs:
  test:
    runs-on: ubuntu-latest
    permissions:
      contents: read
      pull-requests: write
    steps:
      # ... check out the code and run the tests ...
      - name: Upload results to Qualflare
        if: ${{ !cancelled() }} # also when a test failed
        uses: Qualflare/qualflare-action@v1
        with:
          token: ${{ secrets.QUALFLARE_TOKEN }}
          project: myapp
          results: test-results/*.xml
          comment: true
```

- The next run of the same job updates the comment. An older run never replaces a newer result.
- In a matrix, set `comment-name` to the matrix value, so that each job has its own comment.
- The report has no error texts, because they can hold private data. The launch has them.
- A problem with the comment, such as the missing permission, is a warning. It never fails the job.
- Pull requests from forks and from Dependabot get no comment: GitHub gives those runs no secrets, so nothing is uploaded either.

## Inputs

| Input | Required | Default | Description |
|-------|:---:|---|---|
| `token` | ✅ | — | Qualflare project access token (`qfp_…`). Store as an encrypted repo/org **secret**. |
| `project` | ✅ | — | Your Qualflare project identifier (the slug from the dashboard). |
| `results` | ✅ | — | Path or glob to result files, e.g. `test-results/*.xml`. Framework auto-detected. |
| `version` | | `latest` | `qualflare-cli` version to install, e.g. `0.9.4`. Must be 0.9.0 or later: the action stops with an error if an older version is pinned. The report and the comment need 0.12.0 or later. |
| `summary` | | `true` | Show the report on the summary page of the workflow run. `false` turns it off. On a public repository, everybody can read that page. |
| `comment` | | `false` | `true` also writes the report as a comment on the pull request. |
| `comment-name` | | — | Keeps a separate comment under this name, for example for each job of a matrix. |

## Outputs

| Output | Description |
|---|---|
| `launch` | The number of the launch in Qualflare, for example `12`. |
| `url` | The link that opens the launch in Qualflare. Empty with `qf` before 0.12.0. |

## Notes
- **Runners:** Linux and macOS (amd64/arm64) are fully supported; Windows is best-effort.
- **`continue-on-error: true`** on the test step lets results upload even when tests fail (that's when you most want the analysis).
- Get a token at **Project Settings → Access Tokens** in the [Qualflare dashboard](https://app.qualflare.com), and store it as a GitHub secret named `QUALFLARE_TOKEN`.
- The token reaches `qf` through the `QF_TOKEN` environment variable, never as a command-line argument, and is not saved on the runner.
- A self-hosted runner that keeps its home directory between jobs may still hold a token saved by an earlier run with `qf` older than 0.9.0. Run `qf logout <project>` on that runner once to remove it.
- The downloaded `qf` archive is checked against the SHA-256 in the release's `checksums.txt` before it is used. If they differ, the step fails and nothing is installed. That file must carry the signature of our release workflow for the same version, so a file that someone swapped on the release is refused too. This second check needs `openssl`, which GitHub's runners have. Without it there is a warning.
- `qf` also reads its other `QF_` variables (`QF_ENVIRONMENT`, `QF_MILESTONE`, `QF_BRANCH`, `QF_COMMIT`, …) from the job's `env:`.
- Wraps the [`qualflare-cli`](https://github.com/Qualflare/qualflare-cli) (`qf`). Full guide: [GitHub Actions in the Qualflare docs](https://docs.qualflare.com/docs/cli/ci-cd/github-actions).

## License

MIT — see [LICENSE](LICENSE).
