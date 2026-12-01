## Submission

agriql 3.10.1.1: a client for the 'AgriQL' database engine.

## System requirement

The engine library ('libagriql') is optional. Without it the package installs,
documentation examples and tests run, and query functions return an informative
error. The package never downloads anything on CRAN: the configure script only
downloads the engine build when the R-universe build variable `MY_UNIVERSE` is set
or the user sets `AGRIQL_DOWNLOAD=true`.

## Builds with the engine (not on CRAN)

When the optional engine is linked (R-universe, Linux x86_64), `R CMD check` reports
that the static Rust library references `exit`, `abort` and `_exit`. They come from the
Rust standard library's panic handling and are not called in normal operation. CRAN
builds do not link the engine, so this does not apply to the CRAN package.

## R CMD check results

0 errors | 0 warnings | 1 note

* This is a new submission.
