"""Run the pure rule test using the available Lua 5.4 shared library."""
import ctypes, ctypes.util, os
lib = ctypes.CDLL(ctypes.util.find_library("lua5.4") or "liblua5.4.so.0")
lib.luaL_newstate.restype = ctypes.c_void_p
for name in ("luaL_openlibs", "lua_close"):
    getattr(lib, name).argtypes = [ctypes.c_void_p]
lib.luaL_loadfilex.argtypes = [ctypes.c_void_p, ctypes.c_char_p, ctypes.c_char_p]
lib.lua_pcallk.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_int, ctypes.c_int, ctypes.c_longlong, ctypes.c_void_p]
lib.lua_tolstring.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_void_p]
lib.lua_tolstring.restype = ctypes.c_char_p
os.chdir(os.path.dirname(os.path.dirname(__file__)))
L = lib.luaL_newstate()
lib.luaL_openlibs(L)
try:
    status = lib.luaL_loadfilex(L, b"tests/round_state.lua", None)
    if status == 0:
        status = lib.lua_pcallk(L, 0, 0, 0, 0, None)
    if status:
        raise RuntimeError(lib.lua_tolstring(L, -1, None).decode())
finally:
    lib.lua_close(L)
