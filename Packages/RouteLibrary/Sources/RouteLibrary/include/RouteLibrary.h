#ifndef ROUTE_LIBRARY_H
#define ROUTE_LIBRARY_H

#ifdef __cplusplus
extern "C" {
#endif

void *_Nullable route_library_open(const char *_Nonnull config_path);
void route_library_close(void *_Nonnull engine);
char *_Nullable route_library_route(void *_Nonnull engine, const char *_Nonnull request);

#ifdef __cplusplus
}
#endif

#endif
