#' Open an AgriQL database or connect to a server
#'
#' For an AgriQL database file (`.aqdb`) or an in-memory database this creates a
#' connection description: each [aqdb_query()] call opens the database, runs the
#' statement, and closes it again, so the connection holds no open handle.
#'
#' For a server address `agriql://host:port[/database]` it opens one `agriql/2`
#' session: plaintext frames on loopback in `local` mode, otherwise TLS 1.3 with
#' channel-bound authentication, all done by the engine library (this package adds
#' no cryptography). Unset arguments are read from the same environment variables
#' as `agriql connect`: `AGRIQL_SECURITY_MODE`, `AGRIQL_TLS_CA`, `AGRIQL_AUTH_USER`,
#' `AGRIQL_AUTH_PASSWORD`, `AGRIQL_AUTH_TOKEN`, `AGRIQL_TLS_CERT` and
#' `AGRIQL_TLS_KEY`. Close the session with [aqdb_disconnect()].
#'
#' @param path Path to an `.aqdb` file, `":memory:"` for a temporary database, or a
#'   server address `agriql://host:port[/database]`.
#' @param security Server security mode: `"local"`, `"token"`, `"password"` or `"mtls"`.
#' @param ca_cert PEM file of the CA that signed the server certificate (TLS modes).
#' @param user,password User name and password (`"password"` mode).
#' @param token Bearer token (`"token"` mode).
#' @param client_cert,client_key Client certificate and key PEM files (`"mtls"` mode).
#' @param timeout Seconds after which the server stops a statement (at most its own
#'   30 s limit); `NULL` keeps the server's limit.
#' @return An object of class `agriql` (a file or memory database) or
#'   `agriql_wire` (a server session).
#' @examples
#' db <- aqdb_connect()
#' db
#' \dontrun{
#' farm <- aqdb_connect("agriql://db.example.org:5471/farm", security = "password",
#'                      ca_cert = "ca.pem", user = "agronomist",
#'                      password = Sys.getenv("FARM_PASSWORD"))
#' aqdb_frame(aqdb_query(farm, "SELECT plot, yield FROM trial.yield ORDER BY yield DESC LIMIT 5;"))
#' aqdb_disconnect(farm)
#' }
#' @export
aqdb_connect <- function(path = ":memory:", security = NULL, ca_cert = NULL, user = NULL,
                         password = NULL, token = NULL, client_cert = NULL,
                         client_key = NULL, timeout = NULL) {
  if (!is.character(path) || length(path) != 1L || is.na(path) || !nzchar(path)) {
    stop("path must be a single, non-empty string")
  }
  if (grepl("^agriql://", path, ignore.case = TRUE) && !startsWith(path, "agriql://")) {
    stop("write the scheme in lower case: agriql://")
  }
  if (startsWith(path, "agriql://")) {
    return(wire_connect(path, security, ca_cert, user, password, token, client_cert,
                        client_key, timeout))
  }
  if (!identical(path, ":memory:")) {
    path <- normalizePath(path, mustWork = FALSE)
  }
  structure(list(path = path), class = "agriql")
}

#' @export
print.agriql <- function(x, ...) {
  cat("<agriql connection> ", x$path, "\n", sep = "")
  invisible(x)
}

#' Run an AgriQL statement
#'
#' Runs one or more AgriQL statements through the engine's C interface and
#' returns the engine's text result. Use [aqdb_frame()] to turn a tabular
#' result into a data frame.
#'
#' @param db A connection from [aqdb_connect()].
#' @param sql AgriQL statement(s), as a single string.
#' @return The result text, as a single string.
#' @examples
#' if (aqdb_engine_available()) {
#'   db <- aqdb_connect()
#'   cat(aqdb_query(db, "SHOW VERSION;"))
#' }
#' @export
aqdb_query <- function(db, sql) {
  if (inherits(db, "agriql_wire")) {
    if (!is.character(sql) || length(sql) != 1L || is.na(sql)) {
      stop("sql must be a single string")
    }
    text <- .Call(agriql_r_wire_query, db$handle, sql)
    # The server ends each statement's rows with its commit position (lsn=N).
    lines <- strsplit(text, "\n", fixed = TRUE)[[1]]
    return(paste(lines[!grepl("^lsn=[0-9]+$", lines)], collapse = "\n"))
  }
  if (!inherits(db, "agriql")) {
    stop("db is not an agriql connection; create one with aqdb_connect()")
  }
  if (!is.character(sql) || length(sql) != 1L || is.na(sql)) {
    stop("sql must be a single string")
  }
  .Call(agriql_r_query, db$path, sql)
}

#' Convert a tab-separated result to a data frame
#'
#' AgriQL returns tables as tab-separated text with a header line. This turns
#' such text into a data frame of character columns. Text that is not a table is
#' returned as a one-column data frame named `text`.
#'
#' @param text Result text, for example from [aqdb_query()].
#' @return A data frame.
#' @examples
#' aqdb_frame("field\tmoisture\nA1\t0.31\nB2\t0.27")
#' @export
aqdb_frame <- function(text) {
  if (!is.character(text) || length(text) != 1L || is.na(text)) {
    stop("text must be a single string")
  }
  lines <- strsplit(text, "\n", fixed = TRUE)[[1]]
  lines <- sub("\r$", "", lines)
  lines <- lines[nzchar(lines)]
  if (length(lines) < 2L || !grepl("\t", lines[[1]], fixed = TRUE)) {
    return(data.frame(text = lines, stringsAsFactors = FALSE))
  }
  header <- strsplit(lines[[1]], "\t", fixed = TRUE)[[1]]
  rows <- lapply(strsplit(lines[-1], "\t", fixed = TRUE), function(r) {
    length(r) <- length(header)
    r
  })
  frame <- as.data.frame(do.call(rbind, rows), stringsAsFactors = FALSE)
  names(frame) <- header
  frame
}

#' Is the AgriQL engine available?
#'
#' The package installs without the engine library; then [aqdb_frame()] works
#' and [aqdb_query()] explains how to obtain the engine.
#'
#' @return `TRUE` if the package was built with the AgriQL engine.
#' @examples
#' aqdb_engine_available()
#' aqdb_engine_version()
#' @export
aqdb_engine_available <- function() {
  .Call(agriql_r_available)
}

#' @rdname aqdb_engine_available
#' @return `aqdb_engine_version()`: the engine version string, or `NA` without the engine.
#' @export
aqdb_engine_version <- function() {
  .Call(agriql_r_version)
}

wire_connect <- function(url, security, ca_cert, user, password, token, client_cert,
                         client_key, timeout) {
  pick <- function(value, var) {
    if (!is.null(value)) {
      if (!is.character(value) || length(value) != 1L || is.na(value)) {
        stop(sprintf("%s must be a single string", var))
      }
      return(value)
    }
    Sys.getenv(var, "")
  }
  mode <- tolower(pick(security, "AGRIQL_SECURITY_MODE"))
  if (!nzchar(mode)) mode <- "local"
  if (!mode %in% c("local", "token", "password", "mtls")) {
    stop("security must be one of local, token, password, mtls")
  }
  secret <- switch(mode,
    token = pick(token, "AGRIQL_AUTH_TOKEN"),
    password = pick(password, "AGRIQL_AUTH_PASSWORD"),
    ""
  )
  handle <- .Call(agriql_r_wire_connect, url, mode,
                  pick(ca_cert, "AGRIQL_TLS_CA"), pick(client_cert, "AGRIQL_TLS_CERT"),
                  pick(client_key, "AGRIQL_TLS_KEY"), pick(user, "AGRIQL_AUTH_USER"), secret)
  db <- structure(list(url = url, security = mode, handle = handle), class = "agriql_wire")
  if (!is.null(timeout)) aqdb_timeout(db, timeout)
  db
}

#' @export
print.agriql_wire <- function(x, ...) {
  cat("<agriql/2 session> ", x$url, " [", x$security, "]\n", sep = "")
  invisible(x)
}

#' Close a server session
#'
#' Ends an `agriql/2` session opened by [aqdb_connect()]. A session that is never
#' closed is closed when R garbage-collects it. Closing a file or memory database
#' connection does nothing (it holds no open handle).
#'
#' @param db A connection from [aqdb_connect()].
#' @return `NULL`, invisibly.
#' @export
aqdb_disconnect <- function(db) {
  if (inherits(db, "agriql_wire")) .Call(agriql_r_wire_close, db$handle)
  invisible(NULL)
}

#' Set the server-side statement deadline
#'
#' Asks the server to stop each later statement of this session after `seconds`
#' (at most the server's own 30 s limit). A stopped statement fails with
#' `AGRIQL-2810` before it changes anything.
#'
#' @param db An `agriql/2` session from [aqdb_connect()].
#' @param seconds Seconds, or `NULL`/`0` for the server's limit.
#' @return `NULL`, invisibly.
#' @export
aqdb_timeout <- function(db, seconds) {
  if (!inherits(db, "agriql_wire")) stop("db is not an agriql/2 session")
  if (!is.null(seconds) &&
      (!is.numeric(seconds) || length(seconds) != 1L || is.na(seconds) || seconds < 0)) {
    stop("seconds must be a single non-negative number, or NULL")
  }
  # 0 (or 0L) and NULL mean the server's own limit; anything else is at least 1 ms.
  ms <- if (is.null(seconds) || seconds == 0) 0 else min(max(1, round(seconds * 1000)), 4294967295)
  .Call(agriql_r_wire_set_timeout, db$handle, as.numeric(ms))
  invisible(NULL)
}

#' Is the agriql/2 server client available?
#'
#' @return `TRUE` if the package was built against an engine library with the
#'   `agriql/2` client, so [aqdb_connect()] can reach `agriql://` servers.
#' @examples
#' aqdb_wire_available()
#' @export
aqdb_wire_available <- function() {
  .Call(agriql_r_wire_available)
}
