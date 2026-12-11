// SPIKE (not for merge): a tiny Vulkan layer that counts live device memory
// allocations, buffers, images, image views, samplers, descriptor pools and
// pipelines, how many of each failed (and with which VkResult), and the device's
// maxMemoryAllocationCount. Every 50 ms it writes them as JSON to $NV_VKCOUNT_FILE.
// Builds on Linux (cc -shared -fPIC) and Windows (cl /LD).
#define VK_NO_PROTOTYPES
#include <vulkan/vulkan.h>
#include <vulkan/vk_layer.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#ifdef _WIN32
#include <windows.h>
#define EXPORT __declspec(dllexport)
typedef volatile LONG counter;
#define INC(x) InterlockedIncrement(&(x))
#define DEC(x) InterlockedDecrement(&(x))
#define GET(x) InterlockedCompareExchange(&(x), 0, 0)
#define SET(x, v) InterlockedExchange(&(x), (v))
static CRITICAL_SECTION dlock;
#define LOCK() EnterCriticalSection(&dlock)
#define UNLOCK() LeaveCriticalSection(&dlock)
static void sleep_ms(int ms) { Sleep(ms); }
static void replace_file(const char *from, const char *to) { MoveFileExA(from, to, MOVEFILE_REPLACE_EXISTING); }
#else
#include <pthread.h>
#include <unistd.h>
#define EXPORT __attribute__((visibility("default")))
typedef volatile long counter;
#define INC(x) __atomic_add_fetch(&(x), 1, __ATOMIC_SEQ_CST)
#define DEC(x) __atomic_sub_fetch(&(x), 1, __ATOMIC_SEQ_CST)
#define GET(x) __atomic_load_n(&(x), __ATOMIC_SEQ_CST)
#define SET(x, v) __atomic_store_n(&(x), (v), __ATOMIC_SEQ_CST)
static pthread_mutex_t dlock = PTHREAD_MUTEX_INITIALIZER;
#define LOCK() pthread_mutex_lock(&dlock)
#define UNLOCK() pthread_mutex_unlock(&dlock)
static void sleep_ms(int ms) { usleep(ms * 1000); }
static void replace_file(const char *from, const char *to) { rename(from, to); }
#endif

enum { MEM, DEDICATED, BUF, IMG, VIEW, SAMP, DPOOL, PIPE, KINDS };
static const char *NAMES[KINDS] = {"memory", "dedicated", "buffers", "images", "views", "samplers", "descriptor_pools", "pipelines"};
static counter live[KINDS], peak[KINDS], made[KINDS], failed[KINDS], fail_code[KINDS], live_at_fail[KINDS];
static counter max_allocations, heap_mb[4];

static void up(int k) {
	long v = INC(live[k]);
	INC(made[k]);
	LOCK();
	if (v > peak[k]) peak[k] = v;
	UNLOCK();
}
static void down(int k) { DEC(live[k]); }
static VkResult seen(int k, VkResult r) {
	if (r == VK_SUCCESS) { up(k); return r; }
	if (INC(failed[k]) == 1) { SET(fail_code[k], (long)r); SET(live_at_fail[k], GET(live[k])); }
	return r;
}

#define DMAX 65536
static VkDeviceMemory dedicated_mem[DMAX];

static VkInstance the_instance;
static PFN_vkGetInstanceProcAddr next_gipa;
static PFN_vkGetDeviceProcAddr next_gdpa;
static PFN_vkAllocateMemory n_alloc; static PFN_vkFreeMemory n_free;
static PFN_vkCreateBuffer n_cbuf; static PFN_vkDestroyBuffer n_dbuf;
static PFN_vkCreateImage n_cimg; static PFN_vkDestroyImage n_dimg;
static PFN_vkCreateImageView n_cview; static PFN_vkDestroyImageView n_dview;
static PFN_vkCreateSampler n_csamp; static PFN_vkDestroySampler n_dsamp;
static PFN_vkCreateDescriptorPool n_cdp; static PFN_vkDestroyDescriptorPool n_ddp;
static PFN_vkCreateGraphicsPipelines n_cgp; static PFN_vkCreateComputePipelines n_ccp; static PFN_vkDestroyPipeline n_dpipe;
static long limit = 0;

static void write_counts(void) {
	const char *path = getenv("NV_VKCOUNT_FILE");
	if (!path) return;
	char tmp[4096];
	snprintf(tmp, sizeof tmp, "%s.tmp", path);
	FILE *f = fopen(tmp, "w");
	if (!f) return;
	fprintf(f, "{\"max_allocations\":%ld,\"heaps_mb\":[%ld,%ld,%ld,%ld]", (long)GET(max_allocations), (long)heap_mb[0], (long)heap_mb[1], (long)heap_mb[2], (long)heap_mb[3]);
	for (int k = 0; k < KINDS; k++)
		fprintf(f, ",\"%s\":{\"live\":%ld,\"peak\":%ld,\"made\":%ld,\"failed\":%ld,\"fail_code\":%ld,\"live_at_fail\":%ld}", NAMES[k],
			(long)GET(live[k]), (long)GET(peak[k]), (long)GET(made[k]), (long)GET(failed[k]), (long)GET(fail_code[k]), (long)GET(live_at_fail[k]));
	fprintf(f, "}\n");
	fclose(f);
	replace_file(tmp, path);
}

#ifdef _WIN32
static DWORD WINAPI writer(LPVOID arg) { (void)arg; for (;;) { write_counts(); sleep_ms(50); } return 0; }
#else
static void *writer(void *arg) { (void)arg; for (;;) { write_counts(); sleep_ms(50); } return NULL; }
#endif

static VKAPI_ATTR VkResult VKAPI_CALL c_alloc(VkDevice d, const VkMemoryAllocateInfo *i, const VkAllocationCallbacks *a, VkDeviceMemory *m) {
	if (limit > 0 && GET(live[MEM]) >= limit) return seen(MEM, VK_ERROR_TOO_MANY_OBJECTS);
	VkResult r = seen(MEM, n_alloc(d, i, a, m));
	if (r == VK_SUCCESS)
		for (const VkBaseInStructure *s = (const VkBaseInStructure *)i->pNext; s; s = s->pNext)
			if (s->sType == VK_STRUCTURE_TYPE_MEMORY_DEDICATED_ALLOCATE_INFO) {
				up(DEDICATED);
				LOCK();
				for (int j = 0; j < DMAX; j++) if (!dedicated_mem[j]) { dedicated_mem[j] = *m; break; }
				UNLOCK();
			}
	return r;
}
static VKAPI_ATTR void VKAPI_CALL c_free(VkDevice d, VkDeviceMemory m, const VkAllocationCallbacks *a) {
	if (m) {
		down(MEM);
		LOCK();
		for (int j = 0; j < DMAX; j++) if (dedicated_mem[j] == m) { dedicated_mem[j] = 0; down(DEDICATED); break; }
		UNLOCK();
	}
	n_free(d, m, a);
}
#define PAIR(K, CT, DT, cname, dname, ncreate, ndestroy) \
	static VKAPI_ATTR VkResult VKAPI_CALL cname(VkDevice d, const CT *i, const VkAllocationCallbacks *a, DT *o) { return seen(K, ncreate(d, i, a, o)); } \
	static VKAPI_ATTR void VKAPI_CALL dname(VkDevice d, DT o, const VkAllocationCallbacks *a) { if (o) down(K); ndestroy(d, o, a); }
PAIR(BUF, VkBufferCreateInfo, VkBuffer, c_cbuf, c_dbuf, n_cbuf, n_dbuf)
PAIR(IMG, VkImageCreateInfo, VkImage, c_cimg, c_dimg, n_cimg, n_dimg)
PAIR(VIEW, VkImageViewCreateInfo, VkImageView, c_cview, c_dview, n_cview, n_dview)
PAIR(SAMP, VkSamplerCreateInfo, VkSampler, c_csamp, c_dsamp, n_csamp, n_dsamp)
PAIR(DPOOL, VkDescriptorPoolCreateInfo, VkDescriptorPool, c_cdp, c_ddp, n_cdp, n_ddp)
static VKAPI_ATTR VkResult VKAPI_CALL c_cgp(VkDevice d, VkPipelineCache c, uint32_t n, const VkGraphicsPipelineCreateInfo *i, const VkAllocationCallbacks *a, VkPipeline *o) {
	VkResult r = n_cgp(d, c, n, i, a, o); for (uint32_t j = 0; j < n; j++) seen(PIPE, r); return r; }
static VKAPI_ATTR VkResult VKAPI_CALL c_ccp(VkDevice d, VkPipelineCache c, uint32_t n, const VkComputePipelineCreateInfo *i, const VkAllocationCallbacks *a, VkPipeline *o) {
	VkResult r = n_ccp(d, c, n, i, a, o); for (uint32_t j = 0; j < n; j++) seen(PIPE, r); return r; }
static VKAPI_ATTR void VKAPI_CALL c_dpipe(VkDevice d, VkPipeline o, const VkAllocationCallbacks *a) { if (o) down(PIPE); n_dpipe(d, o, a); }

static VKAPI_ATTR VkResult VKAPI_CALL c_create_instance(const VkInstanceCreateInfo *ci, const VkAllocationCallbacks *a, VkInstance *inst) {
	VkLayerInstanceCreateInfo *li = (VkLayerInstanceCreateInfo *)ci->pNext;
	while (li && !(li->sType == VK_STRUCTURE_TYPE_LOADER_INSTANCE_CREATE_INFO && li->function == VK_LAYER_LINK_INFO))
		li = (VkLayerInstanceCreateInfo *)li->pNext;
	if (!li) return VK_ERROR_INITIALIZATION_FAILED;
	next_gipa = li->u.pLayerInfo->pfnNextGetInstanceProcAddr;
	li->u.pLayerInfo = li->u.pLayerInfo->pNext;
	PFN_vkCreateInstance create = (PFN_vkCreateInstance)next_gipa(VK_NULL_HANDLE, "vkCreateInstance");
	static int started = 0;
	if (!started) {
		started = 1;
		if (getenv("NV_VKCOUNT_LIMIT")) limit = atol(getenv("NV_VKCOUNT_LIMIT"));
#ifdef _WIN32
		InitializeCriticalSection(&dlock);
		CloseHandle(CreateThread(NULL, 0, writer, NULL, 0, NULL));
#else
		pthread_t t; pthread_create(&t, NULL, writer, NULL); pthread_detach(t);
#endif
	}
	VkResult r = create(ci, a, inst);
	if (r == VK_SUCCESS) the_instance = *inst;
	return r;
}

static VKAPI_ATTR VkResult VKAPI_CALL c_create_device(VkPhysicalDevice pd, const VkDeviceCreateInfo *ci, const VkAllocationCallbacks *a, VkDevice *dev) {
	VkLayerDeviceCreateInfo *li = (VkLayerDeviceCreateInfo *)ci->pNext;
	while (li && !(li->sType == VK_STRUCTURE_TYPE_LOADER_DEVICE_CREATE_INFO && li->function == VK_LAYER_LINK_INFO))
		li = (VkLayerDeviceCreateInfo *)li->pNext;
	if (!li) return VK_ERROR_INITIALIZATION_FAILED;
	PFN_vkGetInstanceProcAddr gipa = li->u.pLayerInfo->pfnNextGetInstanceProcAddr;
	next_gdpa = li->u.pLayerInfo->pfnNextGetDeviceProcAddr;
	li->u.pLayerInfo = li->u.pLayerInfo->pNext;
	PFN_vkGetPhysicalDeviceProperties props = (PFN_vkGetPhysicalDeviceProperties)gipa(the_instance, "vkGetPhysicalDeviceProperties");
	PFN_vkGetPhysicalDeviceMemoryProperties mprops = (PFN_vkGetPhysicalDeviceMemoryProperties)gipa(the_instance, "vkGetPhysicalDeviceMemoryProperties");
	if (props) { VkPhysicalDeviceProperties p; props(pd, &p); SET(max_allocations, (long)p.limits.maxMemoryAllocationCount); }
	if (mprops) {
		VkPhysicalDeviceMemoryProperties m; mprops(pd, &m);
		for (uint32_t h = 0; h < m.memoryHeapCount && h < 4; h++) heap_mb[h] = (long)(m.memoryHeaps[h].size / 1048576);
	}
	PFN_vkCreateDevice create = (PFN_vkCreateDevice)gipa(the_instance, "vkCreateDevice");
	VkResult r = create(pd, ci, a, dev);
	if (r != VK_SUCCESS) return r;
#define GETP(v, T, name) v = (T)next_gdpa(*dev, name)
	GETP(n_alloc, PFN_vkAllocateMemory, "vkAllocateMemory"); GETP(n_free, PFN_vkFreeMemory, "vkFreeMemory");
	GETP(n_cbuf, PFN_vkCreateBuffer, "vkCreateBuffer"); GETP(n_dbuf, PFN_vkDestroyBuffer, "vkDestroyBuffer");
	GETP(n_cimg, PFN_vkCreateImage, "vkCreateImage"); GETP(n_dimg, PFN_vkDestroyImage, "vkDestroyImage");
	GETP(n_cview, PFN_vkCreateImageView, "vkCreateImageView"); GETP(n_dview, PFN_vkDestroyImageView, "vkDestroyImageView");
	GETP(n_csamp, PFN_vkCreateSampler, "vkCreateSampler"); GETP(n_dsamp, PFN_vkDestroySampler, "vkDestroySampler");
	GETP(n_cdp, PFN_vkCreateDescriptorPool, "vkCreateDescriptorPool"); GETP(n_ddp, PFN_vkDestroyDescriptorPool, "vkDestroyDescriptorPool");
	GETP(n_cgp, PFN_vkCreateGraphicsPipelines, "vkCreateGraphicsPipelines"); GETP(n_ccp, PFN_vkCreateComputePipelines, "vkCreateComputePipelines");
	GETP(n_dpipe, PFN_vkDestroyPipeline, "vkDestroyPipeline");
	return r;
}

EXPORT VKAPI_ATTR PFN_vkVoidFunction VKAPI_CALL vkGetDeviceProcAddr(VkDevice d, const char *n) {
#define HOOK(name, fn) if (!strcmp(n, name)) return (PFN_vkVoidFunction)fn
	HOOK("vkGetDeviceProcAddr", vkGetDeviceProcAddr);
	HOOK("vkAllocateMemory", c_alloc); HOOK("vkFreeMemory", c_free);
	HOOK("vkCreateBuffer", c_cbuf); HOOK("vkDestroyBuffer", c_dbuf);
	HOOK("vkCreateImage", c_cimg); HOOK("vkDestroyImage", c_dimg);
	HOOK("vkCreateImageView", c_cview); HOOK("vkDestroyImageView", c_dview);
	HOOK("vkCreateSampler", c_csamp); HOOK("vkDestroySampler", c_dsamp);
	HOOK("vkCreateDescriptorPool", c_cdp); HOOK("vkDestroyDescriptorPool", c_ddp);
	HOOK("vkCreateGraphicsPipelines", c_cgp); HOOK("vkCreateComputePipelines", c_ccp); HOOK("vkDestroyPipeline", c_dpipe);
	return next_gdpa(d, n);
}

EXPORT VKAPI_ATTR PFN_vkVoidFunction VKAPI_CALL vkGetInstanceProcAddr(VkInstance inst, const char *n) {
	HOOK("vkGetInstanceProcAddr", vkGetInstanceProcAddr);
	HOOK("vkCreateInstance", c_create_instance);
	HOOK("vkCreateDevice", c_create_device);
	HOOK("vkGetDeviceProcAddr", vkGetDeviceProcAddr);
	return next_gipa(inst, n);
}

EXPORT VKAPI_ATTR VkResult VKAPI_CALL vkNegotiateLoaderLayerInterfaceVersion(VkNegotiateLayerInterface *v) {
	if (v->loaderLayerInterfaceVersion > 2) v->loaderLayerInterfaceVersion = 2;
	v->pfnGetInstanceProcAddr = vkGetInstanceProcAddr;
	v->pfnGetDeviceProcAddr = vkGetDeviceProcAddr;
	v->pfnGetPhysicalDeviceProcAddr = NULL;
	return VK_SUCCESS;
}
