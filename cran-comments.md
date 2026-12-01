## Submission

agriql 3.10.1.1: a client for the 'AgriQL' database engine.

## System requirement

The engine library ('libagriql') is optional. Without it the package installs,
documentation examples and tests run, and query functions return an informative
error. The package never downloads anything on CRAN: the configure script only
downloads the engine build when the R-universe build variable `MY_UNIVERSE` is set
or the user sets `AGRIQL_DOWNLOAD=true`.

## R CMD check results

0 errors | 0 warnings | 1 note

* This is a new submission.
