library(agriql)

# Pure-R helpers work with or without the engine.
f <- aqdb_frame("field\tmoisture\nA1\t0.31\nB2\t0.27\n")
stopifnot(identical(names(f), c("field", "moisture")), nrow(f) == 2L, f$moisture[1] == "0.31")
t <- aqdb_frame("not a table")
stopifnot(identical(names(t), "text"), t$text == "not a table")
short <- aqdb_frame("a\tb\tc\n1\t2")
stopifnot(ncol(short) == 3L, is.na(short$c))

db <- aqdb_connect()
stopifnot(inherits(db, "agriql"), identical(db$path, ":memory:"))
stopifnot(inherits(try(aqdb_query(list(), "SHOW VERSION;"), silent = TRUE), "try-error"))
stopifnot(inherits(try(aqdb_query(db, NA_character_), silent = TRUE), "try-error"))

stopifnot(is.logical(aqdb_engine_available()), length(aqdb_engine_available()) == 1L)

if (aqdb_engine_available()) {
  out <- aqdb_query(db, "SHOW VERSION;")
  stopifnot(is.character(out), nzchar(out))
  cat("engine:", aqdb_engine_version(), "\n")
} else {
  msg <- try(aqdb_query(db, "SHOW VERSION;"), silent = TRUE)
  stopifnot(inherits(msg, "try-error"), grepl("libagriql", msg))
  stopifnot(is.na(aqdb_engine_version()))
}
