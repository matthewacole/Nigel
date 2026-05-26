#ifndef MAGPIE_SHIM_H
#define MAGPIE_SHIM_H

#include <stdlib.h>

typedef struct Magpie Magpie;

typedef enum {
    MAGPIE_SUCCESS = 0,
    MAGPIE_ERROR = 1,
    MAGPIE_DID_NOT_RUN = 2
} cmd_exit_code;

Magpie *magpie_create(const char *data_paths);
void magpie_destroy(Magpie *mp);
cmd_exit_code magpie_run_sync(Magpie *mp, const char *command);
char *magpie_get_and_clear_error(Magpie *mp);
char *magpie_get_last_command_status_message(Magpie *mp);
char *magpie_get_last_command_output(const Magpie *mp);
void magpie_stop_current_command(const Magpie *mp);
int magpie_get_thread_status(const Magpie *mp);

#endif