# SchemaTern

Catch breaking API changes in a pull request before they reach client code. SchemaTern compares the base and head commits on the runner. For example, adding `GET /orders` passes the check. Removing an existing `GET /items` fails it and identifies the missing operation.

## Quick start for public repositories

Save this workflow as `.github/workflows/schematern.yml`. Set `specs` to your contract path, or remove that line to use automatic discovery. The example uses read-only checkout, keeps credentials out of the working tree and runs the comparison without additional network requests.

```yaml
name: SchemaTern
on: pull_request
permissions:
  contents: read

jobs:
  contracts:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7.0.1
        with:
          fetch-depth: 0
          persist-credentials: false
      - id: guard
        uses: andriybashta/schematern@v1.0.0
        with:
          specs: api.yaml
          fetch-base: 'false'
      - name: Summarize API changes
        if: always() && steps.guard.outputs.report != ''
        env:
          REPORT: ${{ steps.guard.outputs.report }}
        run: jq '{breaking, safe, waived}' "$REPORT" >> "$GITHUB_STEP_SUMMARY"
```

For a pinned example, see the [test workflow](https://github.com/andriybashta/schematern-test/blob/main/.github/workflows/schematern.yml). Review and pin the full commit SHA before enforcing this check on protected branches. Protect the workflow itself from unreviewed changes.

## What gets checked

- **OpenAPI** — paths, webhooks, callbacks, authorization, request and response schemas, and local references across files.
- **GraphQL SDL** — fields, arguments, types and required values within a file.
- **Protobuf** — field numbers, types, reuse and reservations within a file.

SchemaTern applies compatibility rules. It does not resolve remote references or prove equivalence of arbitrary JSON Schemas. Use one repository-relative glob per line in `specs` to select root contracts. By default, the Action follows local references, ignores changes to server URLs and can fetch missing commits from the origin. It reads time-limited exceptions from `.schematern-ignore.yml` in the base revision.

## Results

| Exit | Meaning |
| --- | --- |
| 0 | No unwaived breaking changes |
| 1 | At least one unwaived breaking change |
| 2 | The comparison could not be completed |

The step exposes `exit` and three local file paths. Use `report` for JSON, `markdown` for the migration table and `sarif` for SARIF 2.1.0. Read them in the same job. To keep results when the check fails, use `if: always()` and check for a nonempty output. Reports can include schema paths, field names and migration examples. Upload only what you intend to share.

## Permissions and runtime

Public pull requests are free. The example needs only `contents: read`. No App, payment, token input or database is required. The Action reads contract files without executing pull request code.

An optional `github-token` with `pull-requests: write` lets the Action post or update a migration comment on same-repository pull requests. Forks are skipped. The `worker` and `license-key` inputs are for separately configured private installations. This release offers no hosted service, subscription or key issuance. See [all inputs](action.yml).

Supported runners are Linux x86-64, Linux arm64 and macOS arm64 with Bash, Git, jq and sha256sum or shasum. Optional HTTP calls require curl. The bundled executables include [Rust dependency notices](licenses/cargo.txt) and [runtime notices](licenses/runtime/README.md).
