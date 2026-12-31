# El ensayo de recuperación (C-P5)

Prueba, **en copia y con datos inventados**, que una base de la contabilidad
volcada como la vuelca el respaldo (`tools/respaldo`) se recupera en un
Postgres vacío con **el libro idéntico** y la app de contabilidad
**funcionando**; y prueba la herramienta con la que se comprobará lo mismo el
día que se restaure una copia de verdad:
`docs/conta/consultas/huella-del-libro.sql`.

No toca producción, ni Supabase, ni ningún servicio de fuera.

## Un solo comando

```bash
PG_BIN=/carpeta/con/psql-y-pg_dump-17 pruebas/conta/restaurar/ensayo.sh
```

Tarda alrededor de un minuto. Termina con la tabla de resultados y la línea
`ENSAYO comprobaciones=… ok=… fallan=0 …`. Sale con código 0 si todo salió
bien, 1 si algo falla, 2 si no se pudo montar y 3 si falta una herramienta.

Si se corta a medias: `pruebas/conta/restaurar/ensayo.sh --limpiar`.

## Qué necesita

- El banco de pruebas de `pruebas/conta` arrancado (puerto 5433; lo explica
  `../README.md` y lo arranca `../pg17.sh`).
- `PG_BIN`: una carpeta con `psql`, `pg_dump`, `pg_dumpall` y `pg_restore`
  **de la versión 17**, que es la que exige el respaldo. Es la misma variable
  que usa `tools/respaldo/pruebas/correr.sh`.
- `initdb`, `pg_ctl` y `postgres` 17 en `/opt/pg17/bin` (o en `CP5_SERVIDOR`),
  para el segundo servidor.
- Correrlo como root (o como el usuario `postgres` del sistema).

Las demás variables (`CP5_PUERTO`, `CP5_DATOS`, `CP5_TMP`, `GRANDE`,
`CONSERVAR`) están explicadas al principio de `ensayo.sh`.

## Qué hace

1. Monta `cp5_origen` en el banco con todas las capas de hoy (c1 a c18, s1,
   p1), las tareas programadas y un libro inventado con sustancia
   (`libro.sql`): tres períodos cerrados, uno abierto, banco importado y
   casado, dos conciliaciones confirmadas, un reverso, dos facturas emitidas
   (una anulada) y un cargo del banco sin casar.
2. Lo vuelca con `sql/respaldo.sql` y `scripts/volcar.sh` del respaldo, **sin
   cambiarles nada**, con un usuario de solo lectura hecho con
   `sql/rol-respaldo.sql`.
3. Arranca **otro servidor** Postgres (otro puerto, otra carpeta, y a
   propósito con otra zona horaria, otro formato de fechas y otro orden de
   texto), prepara una base vacía como un proyecto nuevo de Supabase
   (`proyecto-nuevo.sql`) y carga la copia con
   `scripts/cargar-en-postgres.sh`, que termina con la comparación del propio
   respaldo (`comparar.sh`).
4. Corre la huella en las dos bases y exige que salgan **idénticas fila a
   fila**. Apunta lo que NO volvió solo, lo pone a mano y la exige otra vez.
5. Comprueba que la copia funciona (`estados.sql`, `funciona.sql`): los
   estados y los controles de cada capa dicen lo mismo, la cadena verifica,
   se postea un asiento nuevo por la puerta normal, y los candados siguen
   puestos (no se cambia un asiento posteado, no se escribe en un mes
   cerrado, quien no tiene permiso no lee el libro).
6. **Mutaciones.** Una a una, sobre copias de la restaurada, hace a
   escondidas más de treinta cambios (un centavo, una línea borrada, otra
   fecha, un sello de la cadena, un mes reabierto, una conciliación, el
   cuerpo de una función, un trigger quitado o apagado, la seguridad por fila,
   una policy, un permiso de más, una tarea programada, un usuario nuevo de
   la base…) y exige que la huella **cambie y diga dónde**. Y con tres cambios
   que no cambian nada (VACUUM FULL y reindexar; otra zona horaria y otro
   formato de fechas; volcar y restaurar otra vez) exige que **no** cambie.
7. Mide cuánto tarda la huella con 4,000 asientos más.

## Los archivos

| Archivo | Qué es |
|---|---|
| `ensayo.sh` | El guion: todo lo de arriba, de un tirón |
| `libro.sql` | El libro inventado del origen |
| `cron-de-mentira.sql` | Un `pg_cron` de mentira para el banco (en Supabase es de verdad) |
| `proyecto-nuevo.sql` | Lo que un proyecto nuevo de Supabase ya trae: los roles y sus ajustes |
| `de-fabrica.sql` | Los permisos que Supabase tiene de fábrica sobre `auth`, `storage` y `extensions` |
| `estados.sql` | Los estados financieros y los controles de cada capa, para comparar las dos bases |
| `funciona.sql` | El uso normal y los candados, en la copia restaurada |

## Qué deja

Nada. Al terminar borra `cp5_origen` y el usuario `cp5_lector` del banco,
apaga su segundo servidor y borra su carpeta. Solo crea bases y usuarios que
empiezan por `cp5_`. Con `CONSERVAR=1` lo deja todo para mirar (y después,
`--limpiar`).

## En qué se aparta del respaldo de verdad

- **No se usa `scripts/respaldar-base.sh` entero**, porque cifra y sube la
  copia a Backblaze con restic. El ensayo hace los mismos pasos que ese guion
  entre «tomando la foto» y «volcado: N tablas» (mismos `sql/respaldo.sql` y
  `scripts/volcar.sh`, mismas comprobaciones) y deja la copia en una carpeta.
  El cifrado y el viaje de ida y vuelta los prueba `tools/respaldo/pruebas`.
- **El usuario de solo lectura se llama `cp5_lector`** y no `respaldo` (el
  nombre viene fijo en `sql/rol-respaldo.sql` y el banco es compartido): se
  le cambia el nombre al vuelo, sin tocar el archivo.
- **`ROLES_OMITIR`** lleva los usuarios del banco que no son de la app.
- **El destino es un Postgres pelado**, no un proyecto de Supabase: por eso
  hace falta `de-fabrica.sql` después de cargar (en Supabase esos permisos ya
  están) y por eso Vault y `pg_cron` son de mentira.

## Lo que este ensayo NO prueba

- Que la huella corra en la base de verdad: allí todavía no se ha corrido
  (solo lee; lo que podría fallar es que el SQL Editor corte el resultado o
  que ese Postgres no traiga la función con la que se leen las tablas).
- Los archivos de Storage (la huella solo ve la lista), las funciones de
  borde y los ajustes del panel de Supabase.
- Que la puerta del código del teléfono (el ajuste `pgrst.db_pre_request`
  del rol `authenticator`) no vuelve sola: en el banco ese rol no existe. Se
  sabe por cómo vuelca el respaldo los ajustes de los roles (comentados), y
  aquí se prueba con el otro ajuste que viaja igual (`authenticated`,
  `jit = off`) y con una mutación que enseña cómo sale la fila «rol
  authenticator» en la huella.
