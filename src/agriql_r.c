#include <R.h>
#include <Rinternals.h>
#include <R_ext/Rdynload.h>
#include <string.h>

#ifdef AGRIQL_HAVE_ENGINE
#include "agriql.h"
#endif

static const char *NO_ENGINE =
    "The AgriQL engine library (libagriql) was not found when this package was installed. "
    "Install the binary package from https://sbruices.r-universe.dev, or reinstall from source "
    "with AGRIQL_LIBDIR=/path/to/lib or AGRIQL_DOWNLOAD=true (Linux x86_64).";

SEXP agriql_r_available(void) {
#ifdef AGRIQL_HAVE_ENGINE
    return ScalarLogical(TRUE);
#else
    return ScalarLogical(FALSE);
#endif
}

SEXP agriql_r_version(void) {
#ifdef AGRIQL_HAVE_ENGINE
    const char *v = agriql_version();
    return mkString(v != NULL ? v : "");
#else
    return ScalarString(NA_STRING);
#endif
}

SEXP agriql_r_query(SEXP path, SEXP sql) {
    if (!isString(path) || XLENGTH(path) != 1 || STRING_ELT(path, 0) == NA_STRING)
        error("path must be a single string");
    if (!isString(sql) || XLENGTH(sql) != 1 || STRING_ELT(sql, 0) == NA_STRING)
        error("sql must be a single string");
#ifndef AGRIQL_HAVE_ENGINE
    error("%s", NO_ENGINE);
    return R_NilValue;
#else
    const char *file = translateCharUTF8(STRING_ELT(path, 0));
    const char *open_path = strcmp(file, ":memory:") == 0 ? NULL : file;
    agriql_engine_t *db = NULL;
    if (agriql_open(open_path, &db) != AGRIQL_OK || db == NULL)
        error("AgriQL could not open '%s'", file);

    agriql_result_t *result = agriql_execute(db, translateCharUTF8(STRING_ELT(sql, 0)));
    if (result == NULL || agriql_result_status(result) != AGRIQL_OK) {
        /* Copy the message into R memory before anything is freed. */
        const char *msg = NULL;
        if (result != NULL) msg = agriql_result_text(result);
        if (msg == NULL) {
            agriql_error_t *e = agriql_last_error(db);
            msg = e != NULL ? agriql_error_message(e) : NULL;
        }
        SEXP rmsg = PROTECT(mkCharCE(msg != NULL ? msg : "AgriQL query failed", CE_UTF8));
        if (result != NULL) agriql_free_result(result);
        agriql_close(db);
        error("%s", CHAR(rmsg));
    }
    const char *text = agriql_result_text(result);
    SEXP out = PROTECT(ScalarString(mkCharCE(text != NULL ? text : "", CE_UTF8)));
    agriql_free_result(result);
    agriql_close(db);
    UNPROTECT(1);
    return out;
#endif
}

/* ---- agriql/2 sessions. The handle lives in an external pointer; R's garbage collector
 * closes a session the caller forgot to close. Secrets are passed straight to the engine,
 * which keeps them in zeroizing memory; nothing is cached here. */

static const char *NO_WIRE =
    "This engine library has no agriql/2 client (agriql_wire_*). Reinstall the package against "
    "libagriql_ffi from AgriQL 3.10.1 or later.";

#ifdef AGRIQL_HAVE_WIRE
static void wire_finalize(SEXP xp) {
    agriql_wire_t *w = (agriql_wire_t *) R_ExternalPtrAddr(xp);
    if (w != NULL) {
        agriql_wire_close(w);
        R_ClearExternalPtr(xp);
    }
}

static agriql_wire_t *wire_of(SEXP xp) {
    if (TYPEOF(xp) != EXTPTRSXP) error("not an agriql/2 session");
    agriql_wire_t *w = (agriql_wire_t *) R_ExternalPtrAddr(xp);
    if (w == NULL) error("the agriql/2 session is closed");
    return w;
}
#endif

static const char *arg_str(SEXP x, const char *what) {
    if (!isString(x) || XLENGTH(x) != 1) error("%s must be a single string", what);
    if (STRING_ELT(x, 0) == NA_STRING) return "";
    return translateCharUTF8(STRING_ELT(x, 0));
}

SEXP agriql_r_wire_available(void) {
#ifdef AGRIQL_HAVE_WIRE
    return ScalarLogical(TRUE);
#else
    return ScalarLogical(FALSE);
#endif
}

SEXP agriql_r_wire_connect(SEXP url, SEXP mode, SEXP ca, SEXP cert, SEXP key, SEXP user,
                           SEXP secret) {
    const char *u = arg_str(url, "url"), *m = arg_str(mode, "security"),
               *c = arg_str(ca, "ca_cert"), *cc = arg_str(cert, "client_cert"),
               *ck = arg_str(key, "client_key"), *us = arg_str(user, "user"),
               *se = arg_str(secret, "secret");
#ifndef AGRIQL_HAVE_WIRE
    (void) u; (void) m; (void) c; (void) cc; (void) ck; (void) us; (void) se;
    error("%s", NO_WIRE);
    return R_NilValue;
#else
    agriql_wire_t *w = NULL;
    if (agriql_wire_connect(u, m, c, cc, ck, us, se, &w) != AGRIQL_OK || w == NULL) {
        const char *msg = agriql_wire_thread_error();
        error("%s", msg != NULL ? msg : "agriql/2 connect failed");
    }
    SEXP xp = PROTECT(R_MakeExternalPtr(w, R_NilValue, R_NilValue));
    R_RegisterCFinalizerEx(xp, wire_finalize, TRUE);
    UNPROTECT(1);
    return xp;
#endif
}

SEXP agriql_r_wire_query(SEXP xp, SEXP sql) {
    const char *q = arg_str(sql, "sql");
#ifndef AGRIQL_HAVE_WIRE
    (void) xp; (void) q;
    error("%s", NO_WIRE);
    return R_NilValue;
#else
    agriql_wire_t *w = wire_of(xp);
    agriql_result_t *r = agriql_wire_execute(w, q);
    if (r == NULL) {
        const char *msg = agriql_wire_thread_error();
        error("%s", msg != NULL ? msg : "agriql/2 query failed");
    }
    const char *text = agriql_result_text(r);
    SEXP out = PROTECT(mkCharCE(text != NULL ? text : "", CE_UTF8));
    int ok = agriql_result_status(r) == AGRIQL_OK;
    agriql_free_result(r);
    if (!ok) error("%s", CHAR(out));
    SEXP res = PROTECT(ScalarString(out));
    UNPROTECT(2);
    return res;
#endif
}

SEXP agriql_r_wire_set_timeout(SEXP xp, SEXP ms) {
#if defined(AGRIQL_HAVE_WIRE) && defined(AGRIQL_HAVE_WIRE_TIMEOUT)
    if (!isNumeric(ms) || XLENGTH(ms) != 1) error("timeout must be a single number");
    double v = asReal(ms);
    if (ISNAN(v) || v < 0 || v > 4294967295.0) error("timeout must be 0 .. 4294967295 ms");
    agriql_wire_set_timeout_ms(wire_of(xp), (unsigned int) v);
    return R_NilValue;
#else
    (void) xp; (void) ms;
    error("this engine library has no per-query deadline (agriql_wire_set_timeout_ms)");
    return R_NilValue;
#endif
}

SEXP agriql_r_wire_close(SEXP xp) {
#ifdef AGRIQL_HAVE_WIRE
    if (TYPEOF(xp) == EXTPTRSXP) wire_finalize(xp);
#else
    (void) xp;
#endif
    return R_NilValue;
}

static const R_CallMethodDef call_methods[] = {
    {"agriql_r_query", (DL_FUNC) &agriql_r_query, 2},
    {"agriql_r_wire_available", (DL_FUNC) &agriql_r_wire_available, 0},
    {"agriql_r_wire_connect", (DL_FUNC) &agriql_r_wire_connect, 7},
    {"agriql_r_wire_query", (DL_FUNC) &agriql_r_wire_query, 2},
    {"agriql_r_wire_set_timeout", (DL_FUNC) &agriql_r_wire_set_timeout, 2},
    {"agriql_r_wire_close", (DL_FUNC) &agriql_r_wire_close, 1},
    {"agriql_r_available", (DL_FUNC) &agriql_r_available, 0},
    {"agriql_r_version", (DL_FUNC) &agriql_r_version, 0},
    {NULL, NULL, 0}
};

void R_init_agriql(DllInfo *dll) {
    R_registerRoutines(dll, NULL, call_methods, NULL, NULL);
    R_useDynamicSymbols(dll, FALSE);
    R_forceSymbols(dll, TRUE);
}
