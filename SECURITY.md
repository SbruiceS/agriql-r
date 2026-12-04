# Security

## Reporting a problem

Please report security problems privately through GitHub: open the repository's **Security** tab
and choose **Report a vulnerability**. Do not open a public issue for them. You will get an answer
within a week, and a fix or a plan within 30 days.

Only the latest release gets security fixes.

## What the package does

- **Engine download.** With `AGRIQL_DOWNLOAD=true`, `configure` fetches the prebuilt engine over
  HTTPS only, redirects included, with TLS 1.2 or newer. It checks the archive's SHA-256 against
  the value in `configure` and refuses an archive that contains absolute paths or `..`. Without
  the download, the package builds and works without the engine.
- **Temporary files.** Symbol checks run in a private `mktemp -d` directory, never a predictable
  name in `/tmp`.
- **Transport.** `aqdb_connect("agriql://...")` speaks `agriql/2` through the engine library. In
  the `token`, `password` and `mtls` modes it uses TLS 1.3 with channel-bound authentication.
  The package adds no cryptography of its own.
- **Input.** Arguments are checked for type and length before they reach compiled code;
  `aqdb_timeout()` takes one non-negative number or `NULL`.
