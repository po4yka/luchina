#include "RouteLibrary.h"

#include <cstring>
#include <string>

class ValhallaMobileHttpClient;
void *create_valhalla_actor(const char *config_path, ValhallaMobileHttpClient *http_client);
void delete_valhalla_actor(void *actor);
std::string route(const char *request, void *actor);

void *route_library_open(const char *config_path) {
    try {
        return create_valhalla_actor(config_path, nullptr);
    } catch (...) {
        return nullptr;
    }
}

void route_library_close(void *engine) { delete_valhalla_actor(engine); }

char *route_library_route(void *engine, const char *request) {
    try {
        return strdup(route(request, engine).c_str());
    } catch (...) {
        return nullptr;
    }
}
