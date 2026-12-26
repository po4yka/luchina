#ifndef ROUTE_LIBRARY_H
#define ROUTE_LIBRARY_H

#ifdef __cplusplus
extern "C" {
#endif

/// Opens the engine with a configuration file. The engine gets no network client, so it can only read local files.
/// Returns NULL if the configuration is not correct.
void *_Nullable route_library_open(const char *_Nonnull config_path);
void route_library_close(void *_Nonnull engine);
/// Runs one request. The answer is the JSON of Valhalla, or an object with `code` and `message`. Release it with `free`.
char *_Nullable route_library_route(void *_Nonnull engine, const char *_Nonnull request);

#ifdef __cplusplus
}
#endif

#endif
