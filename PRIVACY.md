# SchemaTern data handling and support

Effective December 20, 2026 · SchemaTern Action v1.0.1

## Public pull requests

GitHub makes the pull request event available on the runner. SchemaTern reads repository names and IDs, visibility, pull request number, ref and base and head commit IDs. It uses this information to select revisions, check access and identify the comparison. Repository names can include GitHub usernames.

The comparison reads supported contract files in both Git revisions, local references and the base revision's waiver file. It can read candidate files before applying the `specs` filter. Keep secrets and personal data out of examples and waivers. A waiver may include a person's handle, a reason and an expiry date.

The quick start checks out both revisions and sets `fetch-base: 'false'`. The comparison runs on your runner with no telemetry or upload to the publisher. If you enable the default `fetch-base` behavior, Git may request missing commits from the repository's origin.

## Who can see results

SchemaTern writes JSON, Markdown and SARIF to the runner's temporary directory. They can contain paths, field names, example values, contract changes, repository details and waiver information. The quick start puts counts in the job summary. Errors can show file paths in logs. The Action does not automatically upload reports.

Workflow steps, runner operators and anyone with access to published logs, artifacts or comments can see what you expose. Public repository logs and comments can be public. Review reports before sharing them. GitHub and your runner configuration govern storage and retention. On self-hosted runners, arrange cleanup of temporary files. See [GitHub's privacy statement](https://docs.github.com/en/site-policy/privacy-policies/github-general-privacy-statement).

## Optional connections

- With `github-token`, the Action can read existing pull request comments and post or update a Markdown report via GitHub's API. It skips comments on fork pull requests.
- With `worker`, the Action requests a GitHub OIDC token and sends it to your configured HTTPS service for authorization. The token can identify the repository, workflow, actor and run. Requests also include the pull request number and head commit ID. A check request includes counts and an exit code. The Action sends no contract files or full report to this service. Enable it only if you trust the operator and have reviewed its terms and retention policy.
- With `license-key`, the Action checks the key locally and disables its own fetching, comments and Worker requests. This release offers no hosted service or keys.

None of these optional inputs is required for the public workflow. As the workflow operator, inform contributors of the data you share and obtain any necessary permissions before enabling additional disclosures.

## Support and privacy requests

For ordinary bugs, [open a public issue](https://github.com/andriybashta/schematern/issues) with the Action version, runner platform, exit code and a minimal synthetic example. Never post credentials, private contracts, unredacted logs or reports. For private support, email [support@aikaapps.com](mailto:support@aikaapps.com).

The publisher, Aika Apps (@andriybashta), receives what you submit when you contact support. Public issues remain on GitHub until edited or removed under GitHub's policies. Email addresses and messages are used to answer requests and kept only as long as needed for that purpose. For access, correction or deletion requests about information held by the publisher, contact [privacy@aikaapps.com](mailto:privacy@aikaapps.com). See the [publisher's privacy policy](https://aikaapps.com/privacy). For runner files or repository records, contact the repository owner or runner operator.
