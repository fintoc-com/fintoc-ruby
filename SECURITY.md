# Security Policy

## Supported Versions

Security fixes are applied to the latest released version of the gem and the current `main` branch. Older releases may not receive backported fixes.

## Reporting a Vulnerability

Please do not open a public issue for a suspected vulnerability in this SDK, especially one involving API keys, JWS signing keys, webhook verification, or financial data.

Report it privately through GitHub's private vulnerability reporting for this repository (Security tab > Report a vulnerability), if enabled. If that option is unavailable, contact the Fintoc team through a private support channel and share only the minimum details needed to reproduce the issue.

Please include:

- A description of the issue and its potential impact
- Steps to reproduce, with API keys, private keys, account identifiers, and financial data removed
- The affected gem version and Ruby version

Please allow time for the report to be investigated and a fix prepared before disclosing it publicly.

## Handling Secrets

Keep Fintoc API keys and any JWS private key out of source control. Load them from environment variables or a secrets manager, restrict file permissions on private keys, and never attach real credentials or unredacted API responses to issues or pull requests. If a secret is exposed, rotate it immediately.
