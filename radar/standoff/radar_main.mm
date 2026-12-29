//  radar_main.mm — inside-game radar dylib (runs inside Standoff2).
//  Reuses StandoffCheat's IL2CPP resolver + ESP extraction, then streams
//  positions to the PC radar over UDP instead of drawing ESP boxes.
#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <dlfcn.h>
#import <pthread.h>
#import <unistd.h>
#import <time.h>
#import <string.h>
#import <sys/socket.h>
#import <netinet/in.h>
#import <arpa/inet.h>
#import "il2cpp_api.h"
#import "il2cpp_resolver.h"
#import "cheat_data.h"
#import "radar_config.h"

IL2CPPResolver* g_resolver = nullptr;
static int g_sock = -1;
static struct sockaddr_in g_addr = {0};
static volatile bool g_running = false;

static float ReadFloat(void* obj, const Il2CppClass* klass, const char* field) {
    const Il2CppFieldInfo* f = il2cpp_class_get_field_from_name(klass, field);
    if (!f) return 0;
    float v = 0; il2cpp_field_get_value(obj, f, &v); return v;
}
static int ReadInt(void* obj, const Il2CppClass* klass, const char* field) {
    const Il2CppFieldInfo* f = il2cpp_class_get_field_from_name(klass, field);
    if (!f) return 0;
    int v = 0; il2cpp_field_get_value(obj, f, &v); return v;
}
static Vector3 GetTransformPosition(void* transform) {
    const Il2CppMethodInfo* m = il2cpp_class_get_method_from_name(g_resolver->classes.Transform, "get_position", 0);
    if (!m) return {};
    Il2CppObject* res = il2cpp_runtime_invoke(m, transform, nullptr, nullptr);
    if (!res) return {};
    return *(Vector3*)il2cpp_object_unbox(res);
}
static void* GetInsideComponent(void* component, const Il2CppClass* targetClass) {
    const Il2CppMethodInfo* m = il2cpp_class_get_method_from_name(g_resolver->classes.Component, "GetComponent", 1);
    if (!m) return nullptr;
    void* params[] = { (void*)targetClass };
    return (void*)il2cpp_runtime_invoke(m, component, params, nullptr);
}
static void* GetAllPlayers() {
    const Il2CppMethodInfo* m = il2cpp_class_get_method_from_name(g_resolver->classes.Object, "FindObjectsOfType", 1);
    if (!m) return nullptr;
    Il2CppObject* typeObj = il2cpp_type_get_object(il2cpp_class_get_type(g_resolver->classes.PlayerController));
    if (!typeObj) return nullptr;
    void* params[] = { typeObj };
    Il2CppException* exc = nullptr;
    return (void*)il2cpp_runtime_invoke(m, nullptr, params, &exc);
}
static float FirstFloat(void* obj, const Il2CppClass* klass, const char* const* names) {
    for (int i = 0; names[i]; i++) {
        if (il2cpp_class_get_field_from_name(klass, names[i])) {
            float v = ReadFloat(obj, klass, names[i]);
            if (v > 0) return v;
        }
    }
    return 0;
}
static int FirstInt(void* obj, const Il2CppClass* klass, const char* const* names) {
    for (int i = 0; names[i]; i++) {
        if (il2cpp_class_get_field_from_name(klass, names[i])) {
            int v = ReadInt(obj, klass, names[i]);
            if (v != 0) return v;
        }
    }
    return 0;
}

static void SendSnapshot() {
    @autoreleasepool {
        void* camera = nullptr;
        const Il2CppMethodInfo* getMain = il2cpp_class_get_method_from_name(g_resolver->classes.Camera, "get_main", 0);
        if (getMain) {
            Il2CppException* exc = nullptr;
            camera = (void*)il2cpp_runtime_invoke(getMain, nullptr, nullptr, &exc);
        }
        if (!camera) return;

        Vector3 localPos = {};
        float localYaw = 0;
        void* camT = GetInsideComponent(camera, g_resolver->classes.Transform);
        if (camT) {
            localPos = GetTransformPosition(camT);
            // Unity forward (x,z) -> yaw radians, 0 = +X, CCW in XZ plane.
            const Il2CppMethodInfo* mf = il2cpp_class_get_method_from_name(g_resolver->classes.Transform, "get_forward", 0);
            if (mf) {
                Il2CppObject* r = il2cpp_runtime_invoke(mf, camT, nullptr, nullptr);
                if (r) {
                    Vector3 fwd = *(Vector3*)il2cpp_object_unbox(r);
                    localYaw = atan2f(fwd.z, fwd.x);
                }
            }
        }

        Il2CppArray* allPlayers = (Il2CppArray*)GetAllPlayers();
        if (!allPlayers) return;
        uintptr_t count = il2cpp_array_length(allPlayers);
        if (count > 64) count = 64;

        const char* hpNames[] = { HP_FIELD_CANDIDATES, nullptr };
        const char* teamNames[] = { TEAM_FIELD_CANDIDATES, nullptr };
        const char* nameNames[] = { NAME_FIELD_CANDIDATES, nullptr };

        NSMutableArray<NSDictionary*>* ents = [NSMutableArray array];
        for (uintptr_t i = 0; i < count; i++) {
            void* player = il2cpp_array_get(allPlayers, i);
            if (!player) continue;
            void* t = GetInsideComponent(player, g_resolver->classes.Transform);
            if (!t) continue;
            Vector3 pos = GetTransformPosition(t);
            if (pos.x == 0 && pos.y == 0 && pos.z == 0) continue;

            NSString* name = @"?";
            const Il2CppFieldInfo* nf = il2cpp_class_get_field_from_name(g_resolver->classes.PlayerController, nameNames[0]);
            if (nf) {
                Il2CppObject* s = nullptr;
                il2cpp_field_get_value(player, nf, &s);
                if (s) {
                    const char* chars = il2cpp_string_chars(s);
                    if (chars) name = [NSString stringWithUTF8String:chars];
                }
            }

            [ents addObject:@{
                @"id": @(i),
                @"x": @(pos.x), @"y": @(pos.z), @"z": @(pos.y),
                @"hp": @(FirstFloat(player, g_resolver->classes.PlayerController, hpNames)),
                @"team": @(FirstInt(player, g_resolver->classes.PlayerController, teamNames)),
                @"name": name
            }];
        }

        NSDictionary* pkt = @{
            @"type": @"snapshot",
            @"t": @([[NSDate date] timeIntervalSince1970]),
            @"local": @{ @"x": @(localPos.x), @"y": @(localPos.z), @"z": @(localPos.y), @"yaw": @(localYaw) },
            @"entities": ents
        };
        NSData* json = [NSJSONSerialization dataWithJSONObject:pkt options:0 error:nil];
        if (json) sendto(g_sock, json.bytes, json.length, 0, (struct sockaddr*)&g_addr, sizeof(g_addr));
    }
}

static void* radarWorker(void*) {
    // Wait for UnityFramework, then bind il2cpp_* and start ticking.
    void* handle = nullptr;
    for (int i = 0; i < 900 && !handle; i++) {
        if (!handle) handle = dlopen("@executable_path/Frameworks/UnityFramework.framework/UnityFramework", RTLD_NOW | RTLD_GLOBAL);
        if (!handle) handle = dlopen("UnityFramework", RTLD_NOW | RTLD_GLOBAL);
        if (!handle) handle = dlopen(NULL, RTLD_LAZY);
        if (!handle) usleep(100 * 1000);
    }
    if (!handle) return nullptr;

    auto bind = [&](const char* n) -> void* { return dlsym(handle, n) ?: dlsym(RTLD_DEFAULT, n); };
    struct { const char* n; void** out; } binds[] = {
        {"il2cpp_domain_get", (void**)&il2cpp_domain_get},
        {"il2cpp_domain_get_assemblies", (void**)&il2cpp_domain_get_assemblies},
        {"il2cpp_assembly_get_image", (void**)&il2cpp_assembly_get_image},
        {"il2cpp_image_get_name", (void**)&il2cpp_image_get_name},
        {"il2cpp_class_from_name", (void**)&il2cpp_class_from_name},
        {"il2cpp_class_get_field_from_name", (void**)&il2cpp_class_get_field_from_name},
        {"il2cpp_class_get_method_from_name", (void**)&il2cpp_class_get_method_from_name},
        {"il2cpp_class_get_methods", (void**)&il2cpp_class_get_methods},
        {"il2cpp_class_get_method_count", (void**)&il2cpp_class_get_method_count},
        {"il2cpp_class_get_name", (void**)&il2cpp_class_get_name},
        {"il2cpp_class_get_namespace", (void**)&il2cpp_class_get_namespace},
        {"il2cpp_field_get_offset", (void**)&il2cpp_field_get_offset},
        {"il2cpp_field_get_name", (void**)&il2cpp_field_get_name},
        {"il2cpp_field_get_value", (void**)&il2cpp_field_get_value},
        {"il2cpp_field_set_value", (void**)&il2cpp_field_set_value},
        {"il2cpp_field_static_get_value", (void**)&il2cpp_field_static_get_value},
        {"il2cpp_field_static_set_value", (void**)&il2cpp_field_static_set_value},
        {"il2cpp_runtime_invoke", (void**)&il2cpp_runtime_invoke},
        {"il2cpp_runtime_invoke_varargs", (void**)&il2cpp_runtime_invoke_varargs},
        {"il2cpp_method_get_name", (void**)&il2cpp_method_get_name},
        {"il2cpp_object_new", (void**)&il2cpp_object_new},
        {"il2cpp_object_unbox", (void**)&il2cpp_object_unbox},
        {"il2cpp_object_get_class", (void**)&il2cpp_object_get_class},
        {"il2cpp_class_from_il2cpp_type", (void**)&il2cpp_class_from_il2cpp_type},
        {"il2cpp_class_get_type", (void**)&il2cpp_class_get_type},
        {"il2cpp_type_get_type", (void**)&il2cpp_type_get_type},
        {"il2cpp_type_get_object", (void**)&il2cpp_type_get_object},
        {"il2cpp_string_new", (void**)&il2cpp_string_new},
        {"il2cpp_string_length", (void**)&il2cpp_string_length},
        {"il2cpp_string_chars", (void**)&il2cpp_string_chars},
        {"il2cpp_array_new", (void**)&il2cpp_array_new},
        {"il2cpp_array_new_specific", (void**)&il2cpp_array_new_specific},
        {"il2cpp_array_class_get", (void**)&il2cpp_array_class_get},
        {"il2cpp_array_get", (void**)&il2cpp_array_get},
        {"il2cpp_array_length", (void**)&il2cpp_array_length},
        {"il2cpp_thread_attach", (void**)&il2cpp_thread_attach},
        {"il2cpp_thread_current", (void**)&il2cpp_thread_current},
        {"il2cpp_thread_get_domain", (void**)&il2cpp_thread_get_domain},
    };
    for (auto& b : binds) { void* p = bind(b.n); if (p) *b.out = p; }
    if (!il2cpp_domain_get) return nullptr;

    // Wait for domain, then resolve classes.
    for (int i = 0; i < 400; i++) {
        if (il2cpp_domain_get()) break;
        usleep(200 * 1000);
    }
    il2cpp_thread_attach(il2cpp_domain_get());
    g_resolver = new IL2CPPResolver();
    if (!g_resolver->Initialize()) return nullptr;

    g_sock = socket(AF_INET, SOCK_DGRAM, 0);
    memset(&g_addr, 0, sizeof(g_addr));
    g_addr.sin_family = AF_INET;
    g_addr.sin_port = htons(PC_PORT);
    inet_pton(AF_INET, PC_IP, &g_addr.sin_addr);
    g_running = true;

    while (g_running) {
        SendSnapshot();
        usleep((useconds_t)(1e6 / TICK_HZ));
    }
    return nullptr;
}

__attribute__((constructor))
static void RadarDylibInit() {
    pthread_t th;
    pthread_create(&th, nullptr, radarWorker, nullptr);
    pthread_detach(th);
}