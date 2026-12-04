# agriql 3.10.1.2

* `aqdb_connect("agriql://host:port[/db]")` opens an `agriql/2` session to an AgriQL server:
  TLS 1.3 with token, password or client-certificate login, done by the engine library. New
  `aqdb_disconnect()`, `aqdb_timeout()` (server-side statement deadline) and
  `aqdb_wire_available()`. Sessions are closed when garbage-collected.
* `configure` links the static engine on macOS (Darwin system libraries) and detects the
  server client with a link probe.
* Security hardening:
  * The engine download is HTTPS-only, including redirects, and requires TLS 1.2 or later. It
    was already checked against a pinned SHA-256. Archive members with absolute paths or `..`
    are now refused as well.
  * The link probe no longer falls back to a predictable `/tmp` directory.
* `aqdb_timeout(db, 0L)` now means the server's limit, as `0` does; before, it set a 1 ms
  deadline. Negative, `NA` and non-numeric values are refused.

# agriql 3.10.1.1

* The package now installs without the AgriQL engine library. `aqdb_frame()` works
  everywhere; `aqdb_query()` explains how to obtain the engine.
* New `aqdb_engine_available()` and `aqdb_engine_version()`.
* `configure` finds the engine through `AGRIQL_LIBDIR`, `pkg-config`, or, on
  Linux x86_64, the published static build (SHA-256 checked; on R-universe or with
  `AGRIQL_DOWNLOAD=true`).
* Fixed: an engine error message was read after its result had been freed.
* Fixed: the package called `agriql_thread_error()`, which the 3.10.1 engine does not export.
* Native routines are registered; arguments are validated; results are UTF-8.

# agriql 3.10.1

* First release.
