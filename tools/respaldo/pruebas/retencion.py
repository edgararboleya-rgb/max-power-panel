"""Lo que la retención promete, calculado aparte (sin restic), para comparar.
Lee fechas ISO por la entrada y escribe las que deben quedar."""
import sys
from datetime import datetime, timedelta
f = sorted(datetime.fromisoformat(l.strip()) for l in sys.stdin)
u = f[-1]
quedan = {x for x in f if x > u - timedelta(days=7)}
dia, mes = {}, {}
for x in f:
    if x > u - timedelta(days=30): dia[x.date()] = x
    if x > u.replace(year=u.year - 1): mes[(x.year, x.month)] = x
quedan |= set(dia.values()) | set(mes.values())
print("\n".join(x.isoformat() for x in sorted(quedan)))
