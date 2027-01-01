"""Headless Shortest Path Forever router (GPL-3.0-or-later, Cillian Berragan) under lupa, for offline tools.
Loads the router files and the baked Nav maps from a copy of the addon and answers Path.FindSync. The copy is in
questdb/.sources/spf, or wherever SPF_ROOT says (github.com/cjber/shortest-path-forever)."""
import base64, zlib, os, sys, time
try: from lupa import lua55 as lupa
except ImportError: from lupa import lua54 as lupa

ROOT = os.environ.get("SPF_ROOT") or os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".sources", "spf")


def need(root=ROOT):
    """Stop with plain words when there is no copy of Shortest Path Forever to read."""
    if not os.path.isfile(os.path.join(root, "Data", "Zones.lua")):
        raise SystemExit("no Shortest Path Forever in %s: clone https://github.com/cjber/shortest-path-forever there, "
                         "or set SPF_ROOT to your copy (questdb/sources.json says which version)" % os.path.normpath(root))
    return root

def make(maps=(0, 1, 2991), root=ROOT):
    need(root)
    L = lupa.LuaRuntime(unpack_returned_tuples=True)
    g = L.globals()
    def b64(s):
        try:
            return base64.b64decode(s if isinstance(s, (bytes, str)) else bytes(s))
        except Exception:
            return None
    def inflate(raw, method=None):
        try:
            return zlib.decompress(raw if isinstance(raw, bytes) else bytes(raw, 'latin-1'))
        except Exception:
            return None
    # strings in lupa are py str unless encoding=None; use bytes round trip through latin-1
    L2 = lupa.LuaRuntime(unpack_returned_tuples=True, encoding=None)
    g = L2.globals()
    def decode64(s):
        return base64.b64decode(s)
    def decompress(b, m=None):
        return zlib.decompress(b)
    g.PY_B64 = decode64
    g.PY_INFLATE = decompress
    L2.execute('''
        C_EncodingUtil = { DecodeBase64 = function(s) local ok, r = pcall(PY_B64, s) if ok then return r end end,
                           DecompressString = function(s) local ok, r = pcall(PY_INFLATE, s) if ok then return r end end }
        Enum = { CompressionMethod = { Zlib = 0 } }
        debugprofilestop = function() return os.clock() * 1000 end
        InCombatLockdown = function() return false end
        canaccessvalue = function() return true end
        GetTime = function() return os.clock() end
        C_Timer = { After = function(_, f) end }
        CreateFrame = function() return setmetatable({}, { __index = function() return function() end end }) end
        unpack = table.unpack
        table.getn = function(t) return #t end
        math.mod = math.fmod
        strsplit = function(sep, s) local out = {} for p in string.gmatch(s, "[^" .. sep .. "]+") do out[#out+1] = p end return table.unpack(out) end
        wipe = function(t) for k in pairs(t) do t[k] = nil end return t end
        tinsert, tremove = table.insert, table.remove
        format = string.format
        strfind, strsub, strlen, strlower, strupper = string.find, string.sub, string.len, string.lower, string.upper
        floor, ceil, abs, min, max, sqrt = math.floor, math.ceil, math.abs, math.min, math.max, math.sqrt
        GetBuildInfo = function() return "1.60.1", "71139" end
        ShortestPathForeverPathData = nil
    ''')
    ns = L2.eval('{ core = { RecordError = function(...) io.stderr:write("RecordError ", tostring((...)), "\\n") end, SafeCall = function(_, f, ...) return f(...) end }, Band = { Holds = function() return false end }, Init = function() end }')
    g.NS = ns
    loader = L2.eval('''function(src, name)
        local f, err = load(src, "=" .. name)
        if not f then error(err) end
        return f("ShortestPathForever", NS)
    end''')
    def run(rel):
        p = os.path.join(root, rel)
        data = open(p, 'rb').read()
        return loader(data, rel.encode())
    for rel in ["Data/RoadCells.lua", "Data/RoadEdges.lua", "Routing/PathCeiling.lua", "Routing/PathGrid.lua", "Routing/Path.lua"]:
        run(rel)
    for m in maps:
        names = sorted(f for f in os.listdir(os.path.join(root, "Nav")) if f.startswith("Nav%d" % m) and f.endswith(".lua") and (f[len("Nav%d" % m):len("Nav%d" % m) + 1] in (".", "_")))
        # Nav<m>.lua first (the header), then its parts
        names.sort(key=lambda f: (0 if f == "Nav%d.lua" % m else 1, int(f[len("Nav%d_" % m):-4]) if f != "Nav%d.lua" % m else 0))
        for f in names:
            run("Nav/" + f)
    return L2, ns

if __name__ == "__main__":
    t = time.time()
    L, ns = make()
    print("loaded in %.1fs" % (time.time() - t))
    print(L.eval('NS.Path ~= nil'), L.eval('NS.Path.HasData(0)'), L.eval('NS.Path.HasData(1)'), L.eval('NS.Path.HasData(2991)'))
