import sqlite3, zlib, sys, numpy as np, json
db=sqlite3.connect("file:%s?mode=ro"%sys.argv[1],uri=True,timeout=10)
print(db.execute("select * from piece where kind like 'far_rasters.meta%'").fetchone())
out={}
for k in ("grounds","roads","offsets","cover_base","cover_region","mask"):
    v=db.execute("select value from piece where kind='far_rasters.layer' and key=?",(k,)).fetchone()[0]
    out[k]=np.frombuffer(zlib.decompress(bytes(v)),np.uint8)
    print(k,out[k].size)
np.savez_compressed(sys.argv[2],**out)
