# agriql

R client for the [AgriQL](https://agriculture-service-of-product-farm.github.io/AgriQL/)
engine, the agriculture-native database language in which measurements keep their units.
This package is a client, not a database.

[![R-CMD-check](https://github.com/SbruiceS/agriql-r/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/SbruiceS/agriql-r/actions/workflows/R-CMD-check.yaml)
[![r-universe](https://sbruices.r-universe.dev/badges/agriql)](https://sbruices.r-universe.dev/agriql)

## Install

From R-universe (a CRAN-style repository built from this GitHub repository):

```r
install.packages("agriql", repos = c("https://sbruices.r-universe.dev", "https://cloud.r-project.org"))
```

On Linux x86_64 the R-universe build includes the AgriQL engine (3.10.1, static).
On macOS and Windows the package installs without it: `aqdb_frame()` works, and
`aqdb_query()` explains how to obtain the engine.

From source, with the engine:

```bash
AGRIQL_DOWNLOAD=true R CMD INSTALL .        # Linux x86_64: published build, SHA-256 checked
AGRIQL_LIBDIR=/path/to/lib R CMD INSTALL .  # an engine you already have (libagriql)
```

## Use

```r
library(agriql)
aqdb_engine_available()
db <- aqdb_connect()                 # or aqdb_connect("season.aqdb")
cat(aqdb_query(db, "SHOW VERSION;"))
aqdb_frame("field\tmoisture\nA1\t0.31")
```

## Engine build

The `engine-3.10.1` release holds `agriql-engine-3.10.1-linux-x86_64.tar.gz`: the
compiled C interface (`lib/libagriql.a`), a header, and the licence. No source code.
`configure` checks its SHA-256 before using it.

## Licence

Apache License 2.0. © Sbruice Singh, Agricultural Service of Product Farm.
