#ifndef CLEANER_FFI_H
#define CLEANER_FFI_H

#include <stdbool.h>
#include <stdint.h>

void cleaner_free_string(char *ptr);
bool cleaner_check_full_disk_access(void);
char *cleaner_scan_installed_apps_json(void);
char *cleaner_find_app_leftovers_json(
    const char *bundle_id,
    const char *app_name,
    const char *app_path,
    const char *icon_path
);
char *cleaner_scan_orphaned_leftovers_json(const char *rules_dir);
char *cleaner_scan_all_junk_json(void);
char *cleaner_safe_trash_paths_json(const char *paths_json, const char *operation);
char *cleaner_get_memory_stats_json(void);
char *cleaner_get_top_memory_processes_json(uint32_t limit);
char *cleaner_free_up_memory_json(const char *pids_json);
char *cleaner_get_log_file_path(void);
void cleaner_log_activity(const char *level, const char *message);
void cleaner_log_deletion(
    const char *operation,
    const char *path,
    uint64_t size_bytes,
    bool success,
    const char *error
);

#endif /* CLEANER_FFI_H */
