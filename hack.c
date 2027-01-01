// hack.c — runtime IL2CPP currency hook. Pure C, no frameworks, no offsets.
// Build: see build.sh

#include <dlfcn.h>
#include <pthread.h>
#include <unistd.h>
#include <stdarg.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <fcntl.h>

typedef void*       (*fn_domain_get)(void);
typedef void**      (*fn_get_assemblies)(void*, size_t*);
typedef void*       (*fn_asm_get_image)(void*);
typedef const char* (*fn_image_get_name)(void*);
typedef void*       (*fn_class_from_name)(void*, const char*, const char*);
typedef void*       (*fn_method_from_name)(void*, const char*, int);
typedef void*       (*fn_thread_attach)(void*);

static fn_domain_get        s_domain_get;
static fn_get_assemblies    s_get_assemblies;
static fn_asm_get_image     s_asm_get_image;
static fn_image_get_name    s_image_get_name;
static fn_class_from_name   s_class_from_name;
static fn_method_from_name  s_method_from_name;
static fn_thread_attach     s_thread_attach;

static char g_path[512];
static int g_hits;
static int g_ready;

int hack_patch_count(void) { return __atomic_load_n(&g_hits, __ATOMIC_RELAXED); }
int hack_il2cpp_ready(void) { return __atomic_load_n(&g_ready, __ATOMIC_RELAXED); }
const char *hack_log_path(void) { return g_path; }

static void L(const char *fmt, ...) {
    if (!g_path[0]) return;
    char buf[1024];
    va_list a; va_start(a, fmt);
    int n = vsnprintf(buf, sizeof buf, fmt, a);
    va_end(a);
    int fd = open(g_path, O_CREAT | O_WRONLY | O_APPEND, 0644);
    if (fd < 0) return;
    if (n > 0) write(fd, buf, (size_t)n);
    write(fd, "\n", 1);
    close(fd);
}

/* ---- replacements ---- */
static int32_t ret_intmax(void *self)  { return 0x7FFFFFFF; }
static int64_t ret_longmax(void *self) { return 0x7FFFFFFFFFFFFFFFLL; }
static bool ret_true(void *self)       { return true; }
static void ret_void(void *self)       { }

static const char *kClasses[] = {
    "PlayerData","Player","PlayerSaveData","SaveManager","SaveGameManager",
    "CurrencyManager","CurrencyData","Wallet","ResourcesManager","Economy",
    "InventoryManager","PlayerManager","GameManager","DataManager","UserData",
    "Profile","HatchManager","MonsterManager","CollectionManager","BreedingManager",
    "PlayerProfile","AccountData","StorageManager", NULL };

static const char *kIntGetters[] = {
    "get_Gems","get_Gold","get_Food","get_Coins","get_GemsAmount","get_GoldAmount",
    "get_FoodAmount","get_Currency","get_HardCurrency","get_SoftCurrency","get_Money",
    "get_GemsCount","get_GoldCount", NULL };

static const char *kBoolGetters[] = {
    "CanAfford","HasEnough","HasEnoughGems","HasEnoughGold","HasCurrency",
    "IsPremium","get_IsPremium","IsVip","get_IsVip","CanBuy", NULL };

static int patch_one(void *klass, const char *m, int argc, void *repl, const char *clsname) {
    void *mi = s_method_from_name(klass, m, argc);
    if (!mi) return 0;
    void **slot = (void **)mi;
    if (!*slot || *slot == repl) return 0;
    *slot = repl;
    L("  patched %s::%s/%d", clsname, m, argc);
    __atomic_add_fetch(&g_hits, 1, __ATOMIC_RELAXED);
    return 1;
}

static void *worker(void *arg) {
    for (int i = 0; i < 600; i++) {
        s_domain_get       = (fn_domain_get)dlsym(RTLD_DEFAULT, "il2cpp_domain_get");
        s_get_assemblies   = (fn_get_assemblies)dlsym(RTLD_DEFAULT, "il2cpp_domain_get_assemblies");
        s_asm_get_image    = (fn_asm_get_image)dlsym(RTLD_DEFAULT, "il2cpp_assembly_get_image");
        s_image_get_name   = (fn_image_get_name)dlsym(RTLD_DEFAULT, "il2cpp_image_get_name");
        s_class_from_name  = (fn_class_from_name)dlsym(RTLD_DEFAULT, "il2cpp_class_from_name");
        s_method_from_name = (fn_method_from_name)dlsym(RTLD_DEFAULT, "il2cpp_class_get_method_from_name");
        s_thread_attach    = (fn_thread_attach)dlsym(RTLD_DEFAULT, "il2cpp_thread_attach");
        if (s_domain_get && s_class_from_name && s_method_from_name) break;
        usleep(500000);
    }
    if (!s_domain_get || !s_class_from_name || !s_method_from_name) {
        L("FATAL: il2cpp symbols not exported");
        return NULL;
    }
    L("symbols resolved, waiting for domain");
    __atomic_store_n(&g_ready, 1, __ATOMIC_RELAXED);

    void *domain = NULL;
    for (int i = 0; i < 600 && !domain; i++) {
        domain = s_domain_get();
        usleep(500000);
    }
    if (!domain) { L("FATAL: no domain"); return NULL; }

    if (s_thread_attach) s_thread_attach(domain);
    usleep(3000000);

    size_t n = 0;
    void **asms = s_get_assemblies ? s_get_assemblies(domain, &n) : NULL;
    if (!asms || !s_asm_get_image) { L("FATAL: no assemblies"); return NULL; }
    L("scanning %zu assemblies", n);

    for (size_t i = 0; i < n; i++) {
        void *img = s_asm_get_image(asms[i]);
        if (!img) continue;
        const char *imgname = s_image_get_name ? s_image_get_name(img) : "?";

        for (int c = 0; kClasses[c]; c++) {
            void *klass = s_class_from_name(img, "", kClasses[c]);
            if (!klass) continue;
            L("class found: %s (%s)", kClasses[c], imgname);

            for (int k = 0; kIntGetters[k]; k++) {
                if (!patch_one(klass, kIntGetters[k], 0, (void *)ret_intmax, kClasses[c]))
                    patch_one(klass, kIntGetters[k], 0, (void *)ret_longmax, kClasses[c]);
            }
            for (int b = 0; kBoolGetters[b]; b++)
                for (int argc = 0; argc <= 2; argc++)
                    patch_one(klass, kBoolGetters[b], argc, (void *)ret_true, kClasses[c]);
        }
    }

    L("done, %d patches", hack_patch_count());
    return NULL;
}

__attribute__((constructor))
static void init(void) {
    const char *home = getenv("HOME");
    if (home) snprintf(g_path, sizeof g_path, "%s/Documents/hack.log", home);
    L("loaded");
    pthread_t t;
    if (pthread_create(&t, NULL, worker, NULL) == 0) pthread_detach(t);
}
