# Respaldo fuera de Supabase

## Qué es

Una copia automática de todo lo que guarda la app (la base de datos y los
archivos: planos, recibos, fotos), en otra empresa, cerrada con una
contraseña que solo tiene el dueño. Si Supabase se cae, si alguien borra algo
o si se pierde la cuenta, con esto se levanta todo otra vez.

- **Quién hace el trabajo:** GitHub, a su hora, sin que nadie toque nada.
- **Dónde quedan las copias:** en Backblaze B2, un almacén de archivos.
- **Cómo van:** cifradas antes de salir. Backblaze solo ve bultos cerrados.
- **Quién avisa si algo falla:** healthchecks.io, por correo. Avisa también si
  el respaldo simplemente *no corrió*, que es la falla que nadie nota.

| Trabajo | Cuándo (hora del Este, en invierno) | Qué hace |
|---|---|---|
| 1 Respaldo de la base | cada 6 horas: 1:23 y 7:23, mañana y tarde | la base entera, con roles y reglas |
| 2 Respaldo de los archivos | cada día, 2:47 am | todos los archivos |
| 3 Limpieza semanal | domingo, 4:17 am | quita lo viejo y revisa el almacén |
| 4 Prueba de restauración | domingo, 6:17 am | **monta la copia de verdad** y compara fila por fila |
| 5 Restaurar todo | a mano | una vez al mes en un proyecto de prueba, o el día malo |
| 6 Ver las copias | a mano | la lista |

En verano es una hora más tarde. GitHub a veces arranca con retraso; es normal.

**Cuánto se guarda:** todas las copias de 7 días, una por día de 30 días y una
por mes de 12 meses. Se guarda más de lo prometido, nunca menos: lo que se
quita sigue escondido 45 días en Backblaze antes de borrarse.

**Lo peor que se puede perder:** 6 horas de datos y 1 día de archivos.

## Qué hay en esta carpeta

- `PASOS-EDGAR.md` — lo que hay que hacer una sola vez (unos 20 minutos, algo
  más si las cuentas piden verificación).
- `RESTAURAR.md` — cómo se recupera, paso por paso.
- `repo-privado/` — lo que se copia al repositorio **privado**, que es donde
  corre. Aquí es solo la plantilla: no hay ninguna clave ni dirección.
- `pruebas/` — la prueba completa con datos inventados (`correr.sh`).

## Lo que NO está en la copia

- **Los valores del Vault de Supabase** (las claves guardadas dentro de la
  base). Se anota solo el nombre. Tenlas en tu gestor de contraseñas.
- **Los trabajos programados** (cron) sí se guardan, en un archivo aparte, y se
  encienden a mano. A propósito: en un proyecto de prueba llamarían a las
  funciones de verdad.
- **Las funciones (Edge Functions)** y sus secretos. El código está en el
  repositorio de la app; los secretos, en tu gestor de contraseñas.
- **Los ajustes del panel de Supabase**: correo, dominios, proveedores de
  entrada, llaves API.

Los usuarios de la app y sus contraseñas (cifradas) sí vuelven con la base.

## Cuánto cuesta al mes

| Servicio | Costo esperado |
|---|---|
| Backblaze B2 | $0 los primeros 10 GB; después $6.95 por cada 1,000 GB al mes |
| GitHub (repositorio privado) | $0: usa unos 500 de los 2,000 minutos gratis al mes (cálculo, no medido) |
| healthchecks.io | $0 con 4 avisos (confirma el límite del plan gratis al abrir la cuenta) |
| Supabase | $0 extra mientras quepa en la bajada incluida en tu plan |

**Un límite que llegará con los años:** para copiar los archivos, el equipo de GitHub
los baja todos a su disco, que tiene unos 14 GB en total y parte ya viene ocupada. Cuando
no quepan, el trabajo sale en rojo diciendo `no cabe en el disco`, sin perder nada de lo
guardado. Con la cuenta de hoy faltan años; si llega, Claude lo parte por carpetas.

Ojo con la última línea de la tabla: cada día se bajan **todos** los archivos. Si pesan 1 GB, son
unos 30 GB al mes; si pesan 5 GB, unos 150. Mira el consumo ("Egress") en
Supabase el primer mes, y otra vez cuando los archivos se dupliquen. Los
precios son de diciembre de 2026.

## Si roban una llave, ¿qué puede hacer el ladrón?

| Llave | Puede | No puede |
|---|---|---|
| Base (`respaldo`) | **leer toda la base**, y eso es mucho: también las contraseñas cifradas de los usuarios, sus sesiones abiertas, su segundo factor y cualquier clave escrita en una tabla o en un trabajo programado. Con eso puede **intentar entrar a la app como otra persona**. Además, si alguna función con permisos de dueño está abierta a todo el mundo, puede llamarla haciéndose pasar por cualquier usuario, el administrador incluido | escribir directamente en las tablas, crear ni borrar. (Aun así es mucho mejor que usar la contraseña principal, que lo puede todo) |
| Storage de Supabase (S3) | **todo con los archivos vivos: leer, cambiar y borrar.** Supabase no ofrece una de solo lectura | tocar la base ni las copias |
| Backblaze (`respaldo-sin-borrar`) | bajar bultos cifrados, subir basura, **esconder** copias | borrarlas de verdad, cambiar el almacén, leer nada sin la contraseña de restic |
| Contraseña de restic, sola | nada | |
| Contraseña de restic + Backblaze | **leer todas las copias**; esconderlas | borrarlas de verdad antes de 45 días |
| Direcciones de healthchecks.io (`AVISO_`) | fingir que un respaldo corrió bien, para tapar que se paró, o mandar alarmas falsas | leer, cambiar ni borrar nada |
| Tu cuenta de GitHub | todo lo anterior: ahí están las llaves juntas | borrar de verdad las copias |
| Tu cuenta de Backblaze (o la llave maestra) | **dejar inservibles todas las copias, también las de hoy.** No puede borrar lo subido en los últimos 30 días, pero una copia nueva se apoya en bultos subidos hace meses (no se repite lo que ya estaba), y esos ya no tienen cerrojo | leer nada sin la contraseña de restic |

Por eso, y contra lo de la última fila no hay otra defensa: **verificación en dos
pasos en GitHub y en Backblaze, y nadie más invitado al repositorio privado.**

### Por qué una llave robada no puede acabar con las copias

1. La llave se crea **sin** el permiso `deleteFiles`. Lo más que logra es
   esconder o tapar un archivo, y lo escondido se guarda 45 días.
2. El almacén nace con cerrojo (Object Lock, modo *compliance*) de 30 días:
   nadie, ni la llave maestra, borra algo subido hace menos de 30 días. Es una
   segunda barrera; la que de verdad protege las copias enteras es la 1.
3. Si alguien vacía el almacén, el siguiente respaldo no empieza de cero
   callado: falla y avisa. Lo mismo si tapa los bultos con basura. Si borra unas
   pocas copias, lo descubre la limpieza del domingo comparando con la lista de
   la semana anterior, y no limpia.
4. Cada domingo se comprueba que la llave siga sin poder borrar.

El plazo que importa es **45 días**: hay que atender el aviso antes.
