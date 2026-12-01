/* The part of the AgriQL C interface (C ABI v1) that this package uses.
 * The engine library is libagriql (static or shared), built from the AgriQL C ABI. */
#ifndef AGRIQL_R_H
#define AGRIQL_R_H

typedef struct agriql_db agriql_engine_t;
typedef struct agriql_result agriql_result_t;
typedef struct agriql_error agriql_error_t;

enum { AGRIQL_OK = 0, AGRIQL_ERROR = 1, AGRIQL_BUSY = 2, AGRIQL_NOMEM = 3, AGRIQL_MISUSE = 4 };

int agriql_open(const char *path, agriql_engine_t **out);
int agriql_close(agriql_engine_t *db);
agriql_result_t *agriql_execute(agriql_engine_t *db, const char *sql);
const char *agriql_result_text(const agriql_result_t *r);
int agriql_result_status(const agriql_result_t *r);
void agriql_free_result(agriql_result_t *r);
agriql_error_t *agriql_last_error(agriql_engine_t *db);
const char *agriql_error_message(const agriql_error_t *e);
const char *agriql_version(void);

#endif
