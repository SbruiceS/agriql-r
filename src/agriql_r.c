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

static const R_CallMethodDef call_methods[] = {
    {"agriql_r_query", (DL_FUNC) &agriql_r_query, 2},
    {"agriql_r_available", (DL_FUNC) &agriql_r_available, 0},
    {"agriql_r_version", (DL_FUNC) &agriql_r_version, 0},
    {NULL, NULL, 0}
};

void R_init_agriql(DllInfo *dll) {
    R_registerRoutines(dll, NULL, call_methods, NULL, NULL);
    R_useDynamicSymbols(dll, FALSE);
    R_forceSymbols(dll, TRUE);
}
