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
