"""Check binary Rojo place chunks and embedded Luau sources (system liblz4)."""
import ctypes, ctypes.util, struct
from pathlib import Path
root=Path(__file__).resolve().parents[2]
unpack=ctypes.CDLL(ctypes.util.find_library('lz4') or 'liblz4.so.1').LZ4_decompress_safe
unpack.argtypes=[ctypes.c_char_p,ctypes.c_void_p,ctypes.c_int,ctypes.c_int]
unpack.restype=ctypes.c_int
for version,src in [('0.0.1','src'),('0.1.0','phase1a'),('0.1.1','phase1a1'),('0.1.2','phase1a2'),('0.1.3','phase1a3'),('0.1.4','phase1a4')]:
    file=root/f'builds/INCURSION-v{version}.rbxl'
    buf=file.read_bytes()
    assert buf[:16]==b'<roblox!\x89\xff\r\n\x1a\n\x00\x00'
    count,total=struct.unpack_from('<II',buf,16)
    i=32
    classes={}
    props=[]
    while i<len(buf):
        tag,csize,size,_=struct.unpack_from('<4sIII',buf,i)
        i+=16
        raw=buf[i:i+(csize or size)]
        i+=len(raw)
        if csize:
            result=ctypes.create_string_buffer(size)
            assert unpack(raw,result,csize,size)==size
            raw=result.raw
        assert len(raw)==size
        if tag==b'INST':
            length=struct.unpack_from('<I',raw,4)[0]
            classes[raw[8:8+length].decode()]=struct.unpack_from('<I',raw,9+length)[0]
        if tag==b'PROP':
            props.append(raw)
    assert tag==b'END\x00' and i==len(buf)
    assert len(classes)==count and sum(classes.values())==total
    assert classes['Script']==classes['LocalScript']==1 and classes['ModuleScript']==3
    sources=[p.read_bytes() for p in (root/src).glob('*/*.lua')]
    assert len(sources)==5
    assert all(any(code in p for p in props) for code in sources)
    if src=='phase1a':
        assert classes['Part']>1000 and classes['Camera']==1
        for name in [b'FlightServer',b'FlightLab',b'FlightClient',b'EditorPreview']:
            assert any(name in p for p in props)
    if src in ('phase1a1','phase1a2','phase1a3','phase1a4'):
        assert classes['Part']>100 and classes['WedgePart']>1000 and classes['Camera']==1
        for name in [b'PlanetServer',b'PlanetLab',b'PlanetClient',b'EditorPreview']:
            assert any(name in p for p in props)
    print("PASS",file.name,total,"instances, 5 matching sources")
