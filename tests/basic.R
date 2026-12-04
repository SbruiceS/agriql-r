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

# agriql/2 sessions.
stopifnot(is.logical(aqdb_wire_available()), length(aqdb_wire_available()) == 1L)
stopifnot(inherits(try(aqdb_connect("agriql://127.0.0.1:1", security = "plaintext"),
                       silent = TRUE), "try-error"))
stopifnot(inherits(try(aqdb_timeout(db, 1), silent = TRUE), "try-error"))
stopifnot(is.null(aqdb_disconnect(db)))
if (aqdb_wire_available()) {
  # Nothing listens on port 1: a clear connection error, not a hang or a crash.
  refused <- try(aqdb_connect("agriql://127.0.0.1:1", security = "local"), silent = TRUE)
  stopifnot(inherits(refused, "try-error"))
}
url <- Sys.getenv("AGRIQL_TEST_URL", "")
if (nzchar(url) && aqdb_wire_available()) {
  s <- aqdb_connect(url, security = "local")
  stopifnot(inherits(s, "agriql_wire"))
  aqdb_query(s, "CREATE TABLE r_plots (id INT32 PRIMARY KEY, crop TEXT, y FLOAT64 UNIT T_PER_HA);")
  aqdb_query(s, "INSERT INTO r_plots VALUES (1, 'maize', 4.5), (2, 'wheat', 3.0);")
  f <- aqdb_frame(aqdb_query(s, "SELECT id, crop FROM r_plots WHERE y > 3500 KG_PER_HA;"))
  stopifnot(identical(f$crop, "maize"), !any(grepl("^lsn=", f$id)))
  err <- try(aqdb_query(s, "SELECT nope FROM r_plots;"), silent = TRUE)
  stopifnot(inherits(err, "try-error"), grepl("AGRIQL-", err))
  aqdb_timeout(s, NULL)
  aqdb_disconnect(s)
  stopifnot(inherits(try(aqdb_query(s, "SHOW VERSION;"), silent = TRUE), "try-error"))
  cat("agriql/2 live tests passed against", url, "\n")
}
