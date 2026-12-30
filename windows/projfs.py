"""A thin binding of the Windows Projected File System: every file the new folder lacks becomes a question to `ask`."""
import ctypes as C, os, threading, traceback
from ctypes import wintypes as W
HR = C.c_long; NOTFOUND = C.c_long(0x80070002).value; NOMEM = C.c_long(0x8007007A).value
class GUID(C.Structure): _fields_ = [('b', C.c_ubyte*16)]
class Basic(C.Structure): _fields_ = [('IsDirectory',C.c_ubyte),('FileSize',C.c_int64),('Creation',C.c_int64),('Access',C.c_int64),('Write',C.c_int64),('Change',C.c_int64),('Attributes',C.c_uint32)]
class Version(C.Structure): _fields_ = [('Provider',C.c_ubyte*128),('Content',C.c_ubyte*128)]
class Placeholder(C.Structure): _fields_ = [('Basic',Basic),('Ea',C.c_uint32*2),('Security',C.c_uint32*2),('Streams',C.c_uint32*2),('Version',Version),('Var',C.c_ubyte*1)]
class Data(C.Structure): _fields_ = [('Size',C.c_uint32),('Flags',C.c_uint32),('Ctx',C.c_void_p),('CommandId',C.c_int32),('FileId',GUID),('StreamId',GUID),('Path',C.c_wchar_p),('Version',C.c_void_p),('Pid',C.c_uint32),('Image',C.c_wchar_p),('Instance',C.c_void_p)]
START = C.WINFUNCTYPE(HR, C.POINTER(Data), C.POINTER(GUID)); GETENUM = C.WINFUNCTYPE(HR, C.POINTER(Data), C.POINTER(GUID), C.c_wchar_p, C.c_void_p)
INFO = C.WINFUNCTYPE(HR, C.POINTER(Data)); GETDATA = C.WINFUNCTYPE(HR, C.POINTER(Data), C.c_uint64, C.c_uint32)
class Callbacks(C.Structure): _fields_ = [('a',START),('b',START),('c',GETENUM),('d',INFO),('e',GETDATA),('f',C.c_void_p),('g',C.c_void_p),('h',C.c_void_p)]
def basic(f):
    s = os.stat(f); t = lambda x: int(x*10**7)+116444736000000000; d = os.path.isdir(f)
    return Basic(1 if d else 0, 0 if d else s.st_size, t(s.st_ctime), t(s.st_atime), t(s.st_mtime), t(s.st_mtime), 16 if d else 128)
class Projection:
    """ask(relative path, process image) -> real file or folder to show, or None; names(relative folder) -> names to list"""
    def __init__(s, root, ask, names):
        s.L = L = C.WinDLL('ProjectedFSLib.dll'); s.enums = {}; s.lock = threading.RLock(); s.root = root
        L.PrjAllocateAlignedBuffer.restype = C.c_void_p; L.PrjAllocateAlignedBuffer.argtypes = [C.c_void_p, C.c_size_t]; L.PrjFreeAlignedBuffer.argtypes = [C.c_void_p]
        L.PrjWriteFileData.argtypes = [C.c_void_p, C.POINTER(GUID), C.c_void_p, C.c_uint64, C.c_uint32]; L.PrjWritePlaceholderInfo.argtypes = [C.c_void_p, C.c_wchar_p, C.POINTER(Placeholder), C.c_uint32]
        L.PrjFillDirEntryBuffer.argtypes = [C.c_wchar_p, C.POINTER(Basic), C.c_void_p]; L.PrjFileNameMatch.argtypes = [C.c_wchar_p, C.c_wchar_p]; L.PrjFileNameMatch.restype = C.c_ubyte; L.PrjFileNameCompare.argtypes = [C.c_wchar_p, C.c_wchar_p]
        def safe(f):
            def g(*a):
                try:
                    with s.lock: return f(*a)
                except Exception: traceback.print_exc(); return NOTFOUND
            return g
        key = lambda g: bytes(g.contents.b)
        def start(d, g): s.enums[key(g)] = [d.contents.Path or '', None, 0]; return 0
        def end(d, g): s.enums.pop(key(g), None); return 0
        def enum(d, g, pat, buf):
            import functools
            e = s.enums[key(g)]
            if e[1] is None or d.contents.Flags & 1:
                L_ = [n for n in names(e[0]) if not pat or L.PrjFileNameMatch(n[0], pat)]; e[1] = sorted(L_, key=functools.cmp_to_key(lambda a,b: L.PrjFileNameCompare(a[0], b[0]))); e[2] = 0
            first = True
            while e[2] < len(e[1]):
                n, f = e[1][e[2]]; r = L.PrjFillDirEntryBuffer(n, C.byref(basic(f)), buf)
                if r != 0: return NOMEM if first else 0
                e[2] += 1; first = False
            return 0
        def info(d):
            p = d.contents.Path; f = ask(p, d.contents.Image or '')
            if f is None: return NOTFOUND
            x = Placeholder(); x.Basic = basic(f); return L.PrjWritePlaceholderInfo(d.contents.Ctx, p, C.byref(x), C.sizeof(x))
        def data(d, off, n):
            f = ask(d.contents.Path, d.contents.Image or '')
            if f is None: return NOTFOUND
            with open(f,'rb') as h:
                h.seek(off)
                while n > 0:
                    b = h.read(min(n, 1<<20))
                    if not b: break
                    m = L.PrjAllocateAlignedBuffer(d.contents.Ctx, len(b)); C.memmove(m, b, len(b)); r = L.PrjWriteFileData(d.contents.Ctx, C.byref(d.contents.StreamId), m, off, len(b)); L.PrjFreeAlignedBuffer(m)
                    if r != 0: return r
                    off += len(b); n -= len(b)
            return 0
        s.cb = Callbacks(START(safe(start)), START(safe(end)), GETENUM(safe(enum)), INFO(safe(info)), GETDATA(safe(data)), None, None, None)
        os.makedirs(root, exist_ok=True); g = GUID((C.c_ubyte*16)(*os.urandom(16)))
        L.PrjMarkDirectoryAsPlaceholder.argtypes = [C.c_wchar_p, C.c_wchar_p, C.c_void_p, C.POINTER(GUID)]; r = L.PrjMarkDirectoryAsPlaceholder(root, None, None, C.byref(g)); assert r == 0, hex(r & 0xffffffff)
        s.ctx = C.c_void_p(); L.PrjStartVirtualizing.argtypes = [C.c_wchar_p, C.POINTER(Callbacks), C.c_void_p, C.c_void_p, C.POINTER(C.c_void_p)]
        r = L.PrjStartVirtualizing(root, C.byref(s.cb), None, None, C.byref(s.ctx)); assert r == 0, hex(r & 0xffffffff)
    def forget(s): s.L.PrjClearNegativePathCache.argtypes = [C.c_void_p, C.POINTER(C.c_uint32)]; s.L.PrjClearNegativePathCache(s.ctx, C.byref(C.c_uint32()))
    def stop(s): s.L.PrjStopVirtualizing.argtypes = [C.c_void_p]; s.L.PrjStopVirtualizing(s.ctx)
