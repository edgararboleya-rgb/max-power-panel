#!/usr/bin/env bash
# =====================================================================
# ataques.sh — ¿se nota cuando alguien esconde copias? ¿Y salen alarmas
# falsas en la vida normal? Todo local y con las fechas simuladas.
#   HERR=<carpeta con restic, rclone, minio y mc>  ./ataques.sh
#   DIAS=80   días de vida normal (0 = saltarla)
#   GUIONES=<carpeta>  otra versión de repo-privado (para ver que las escenas la atrapan)
# Usa los guiones de repo-privado sin cambiar, salvo revisar-llave-b2.sh, que
# pregunta a Backblaze (se prueba en correr.sh). Lo que se guarda es de juguete.
# Esconder un objeto de snapshots/ es, para restic, que ya no está: en las
# escenas de carpeta se borra; en las del rescate se esconde de verdad (MinIO).
# =====================================================================
set -u
AQUI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
: "${HERR:?}"; export PATH="$HERR:$PATH" LC_ALL=C.UTF-8 TZ=UTC
unset HTTP_PROXY http_proxy AHORA_FALSO; export NO_PROXY=127.0.0.1 no_proxy=127.0.0.1
W="$(mktemp -d "${PRUEBA_TMP:-/tmp}/resp-ataques.XXXXXX")"; mkdir -p "$W/reg" "$W/tmp" "$W/falso" "$W/datos"
PM=${PUERTO_ATAQUES:-19390}; bien=0; mal=0; procesos=()
limpiar() { for p in "${procesos[@]}"; do kill "$p" 2>/dev/null; done; [ "${GUARDAR:-no}" = si ] || rm -rf "$W"; }
trap limpiar EXIT
si() { if [ "$1" -eq 0 ]; then bien=$((bien + 1)); echo "  bien  $2"; else mal=$((mal + 1)); echo "  MAL   $2"; fi; }

export RESTIC_CLAVE=restic-de-juguete SIN_AVISO=si AVISO_URL='' CANDADO_ESPERA=3 CANDADO_PAUSA=1
cp "$AQUI/fecha-falsa.sh" "$W/falso/date"
cp -r "${GUIONES:-$AQUI/../repo-privado}" "$W/repo"; G="$AQUI/../RESTAURAR.md"
printf '#!/usr/bin/env bash\nexit 0\n' > "$W/repo/scripts/revisar-llave-b2.sh"
# Los trabajos 1 y 2 sin la base ni Storage: empiezan, guardan y miran igual.
cat > "$W/repo/scripts/mini.sh" <<'FIN'
#!/usr/bin/env bash
source "$(dirname "${BASH_SOURCE[0]}")/comun.sh"
empezar "mini $1"; usar_restic
d="$TRABAJO/$1"; mkdir -p "$d"; cp -r "$DATOS/." "$d/"; head -c 20000 /dev/urandom > "$d/cambia.bin"
PRIMERA_VEZ="${CREAR_ALMACEN:-${PRIMERA_VEZ:-no}}" guardar_y_mirar "$1" "$d"
FIN
chmod +x "$W/repo/scripts/"*.sh
head -c 300000 /dev/urandom > "$W/datos/fijo.bin"; echo hola > "$W/datos/nota.txt"; export DATOS="$W/datos"
S="$W/repo/scripts"; BASE=("$S/mini.sh" base); ARCH=("$S/mini.sh" archivos); LIMP=("$S/limpiar.sh")
rs() { RESTIC_PASSWORD="$RESTIC_CLAVE" restic "$@"; }
f() { date -u -d "@$1" '+%F %T'; }
corre() { # corre NOMBRE HORA(segundos) programa... -> RC y su registro. Con VAR=valor delante, igual.
  local n="$1" t="$2"; shift 2
  env AHORA_FALSO="$t" RESTIC_HORA="$(f "$t")" PATH="$W/falso:$PATH" RUNNER_TEMP="$W/tmp" "$@" >"$W/reg/$n.log" 2>&1; RC=$?; N="$n"; }
dice() { grep -qE -- "$1" "$W/reg/$N.log"; }
alerta() { [ "$RC" -ne 0 ] && dice "ALERTA: $1"; }
copia() { # copia ETIQUETA HORA: directa, la misma orden que usa "guardar"
  mkdir -p "$W/d"; cp -r "$W/datos/." "$W/d/"; head -c 20000 /dev/urandom > "$W/d/cambia.bin"
  rs backup -q --host respaldo --tag "$1" --group-by host,tags --time "$(f "$2")" "$W/d" >/dev/null 2>&1 || echo "  MAL copia $1"; }
nuevo() { rs init -q; RESTIC_PASSWORD="$RESTIC_CLAVE" python3 "$AQUI/llave-ligera.py" "$RESTIC_REPOSITORY" 2>/dev/null || echo "        (sin python cryptography: ira mucho mas despacio)"; }
clona() { rm -rf "${W:?}/$2"; cp -r "$W/$1" "$W/$2"; export RESTIC_REPOSITORY="$W/$2"; }
meta() { rs snapshots --json | jq -r 'sort_by(.time)[] | "\(.id) \(.tags[0]) \(.time[0:19] + "Z" | fromdate)"'; }
esconde() { local i; mkdir -p "$W/quitadas"; while read -r i _; do mv "$RESTIC_REPOSITORY/snapshots/$i" "${QUITADAS:-$W/quitadas}/"; done; }
hay() { rs snapshots --tag "$1" --json | jq length; }
H=3600; D=86400
basura() { head -c 300 /dev/urandom > "$RESTIC_REPOSITORY/snapshots/$(echo x | sha256sum | cut -c1-64)"; }
repone() { cp --update=none "$1/"* "$RESTIC_REPOSITORY/snapshots/" 2>/dev/null || cp -n "$1/"* "$RESTIC_REPOSITORY/snapshots/"; }   # vuelve a subir lo que falte de esa carpeta
sin_basura() { rm -f "$RESTIC_REPOSITORY/snapshots/$(echo x | sha256sum | cut -c1-64)"; }
trampa() { printf '#!/usr/bin/env bash\n%s\nexec "%s" "$@"\n' "$1" "$HERR/restic" > "$W/falso/restic"; chmod +x "$W/falso/restic"; }   # algo pasa justo cuando el guion llama a restic
sin_trampa() { rm "$W/falso/restic"; }
# Un domingo de verdad: base 0:23, 6:23, 12:23 y 18:23; archivos 7:47; limpieza 9:17.
# DOM es la hora de la limpieza de "hoy" y las demás van a su distancia.
DOM="$(date +%s)"
semana() { # semana HORA_DE_LIMPIEZA: todo lo que se guarda entre esa y la siguiente (6 días y pico)
  local k; for k in $(seq 0 27); do
    copia base $(($1 + 3 * H + 360 + k * 6 * H))
    [ $((k % 4)) -ne 3 ] || copia archivos $(($1 + D - 5400 + (k / 4) * D)); done; }

echo "== un almacen con 73 dias de vida"
export RESTIC_REPOSITORY="$W/sano"; nuevo
for d in $(seq 73 -1 15); do copia base $((DOM - d * D)); copia archivos $((DOM - d * D + H)); done
corre l0 $((DOM - 14 * D)) env PRIMERA_LIMPIEZA=si "${LIMP[@]}"; si $RC "primera limpieza, con su casilla"
cp -r "$W/sano" "$W/hace14"; semana $((DOM - 14 * D)); corre l1 $((DOM - 7 * D)) "${LIMP[@]}"; si $RC "segunda limpieza"
cp -r "$W/sano" "$W/hace7"; semana $((DOM - 7 * D))
meta > "$W/meta.txt"; L=$((DOM - 7 * D)); T1=$((DOM + 3 * H + 360))
echo "        copias a la vista: $(wc -l < "$W/meta.txt")"

echo "== solo con la llave de Backblaze"
clona sano c0; corre c0-base $((DOM - 600)) "${BASE[@]}"; a=$RC; corre c0-arch $((DOM - 500)) "${ARCH[@]}"; b=$RC; corre c0-limp "$DOM" "${LIMP[@]}"
[ "$a$b$RC" = 000 ]; si $? "control: sin ladron, los tres en verde"
clona sano a1; awk -v l=$L '$3 > l' "$W/meta.txt" | esconde; n="$(hay limpieza)"
corre a1-limp0 "$DOM" "${LIMP[@]}"; alerta 'en la ultima semana solo hay 0 copias' && [ "$(hay limpieza)" = "$n" ]; si $? "esconde todo lo de despues de la lista: la limpieza avisa y NO escribe una lista que lo de por bueno"
corre a1-base "$DOM" "${BASE[@]}"; alerta "la copia anterior de 'base' es de hace 1[67][0-9] horas" && dice 'La de hoy si quedo guardada: se bajo otra vez'; si $? "y ya antes aviso el respaldo de la base, guardando la de hoy"
corre a1-arch "$DOM" "${ARCH[@]}"; alerta "la copia anterior de 'archivos' es de hace"; si $? "y el de los archivos"
corre a1-base2 "$T1" "${BASE[@]}"; si $RC "(la siguiente del 1 sale verde: por eso la guia dice que una ALERTA nunca es un rojo suelto)"
grep -q 'aunque la siguiente' "$W/reg/a1-base.log" && grep -qi 'ALERTA. nunca' "$G"; si $? "lo dicen el aviso y la guia"
corre a1-limp "$T1" "${LIMP[@]}"; alerta 'en la ultima semana solo hay 2 copias' && [ "$(hay limpieza)" = "$n" ]; si $? "la limpieza sigue avisando"
for n in 1 2 5 14; do   # el almacen vuelve a estar como hace N dias
  if [ $n = 14 ]; then clona hace7 "m$n"; meta | awk -v l=$((DOM - 14 * D)) '$3 > l' | esconde; else clona sano "m$n"; awk -v l=$((DOM - n * D)) '$3 > l' "$W/meta.txt" | esconde; fi
  corre "m$n-base" "$DOM" "${BASE[@]}"; a=1; alerta 'la copia anterior|faltan' && a=0; corre "m$n-arch" "$DOM" "${ARCH[@]}"; b=1; alerta 'la copia anterior|faltan' && b=0
  corre "m$n-limp" "$DOM" "${LIMP[@]}"; c=1; alerta '' && c=0
  if [ $n = 1 ]; then [ "$a$b$c" = 011 ]; si $? "marcha atras de 1 dia: avisa el 1 (LIMITE conocido: el 2 y el 3 no)"
  elif [ $n = 2 ]; then [ "$a$b$c" = 010 ]; si $? "marcha atras de 2 dias: avisan el 1 y el 3"
  else [ "$a$b$c" = 000 ]; si $? "marcha atras de $n dias: avisan los tres"; fi
done
clona sano a4; awk '$2 != "limpieza" && !visto[$2]++ {next} 1' "$W/meta.txt" | esconde; corre a4 "$DOM" "${BASE[@]}"; alerta "no esta la lista.*ademas, la copia anterior de 'base'"; a=$?; corre a4b "$T1" "${BASE[@]}"; [ $a = 0 ] && alerta 'no esta la lista'; si $? "esconde todo menos la primera de cada tipo, y las listas: avisa el siguiente respaldo, no el domingo, y sigue avisando"
# El ladrón paciente: va detrás de cada trabajo durante una semana entera.
paciente() { # paciente NOMBRE CADA_CUANTAS_BASE CADA_CUANTOS_DIAS TOPE_BASE TOPE_ARCH: esconde la que ya no es la última
  local k t nb=0 na=0 x; clona hace7 "$1"; rojos=0; mkdir "$W/quitadas-$1"
  for k in $(seq 0 27); do t=$((L + 3 * H + 360 + k * 6 * H))
    corre "$1-b$k" $t "${BASE[@]}"; [ $RC -eq 0 ] || rojos=$((rojos + 1))
    if [ $((k % $2)) -ne 0 ] && [ $nb -lt "$4" ]; then x="$(rs snapshots --tag base --json | jq -r 'sort_by(.time)[-1].id')"; echo "$x" | QUITADAS="$W/quitadas-$1" esconde; nb=$((nb + 1)); fi
    if [ $((k % 4)) -eq 3 ]; then corre "$1-a$k" $((L + D - 5400 + (k / 4) * D)) "${ARCH[@]}"; [ $RC -eq 0 ] || rojos=$((rojos + 1))
      if [ $((k / 4 % $3)) -ne 0 ] && [ $na -lt "$5" ]; then x="$(rs snapshots --tag archivos --json | jq -r 'sort_by(.time)[-1].id')"; echo "$x" | QUITADAS="$W/quitadas-$1" esconde; na=$((na + 1)); fi; fi
  done; corre "$1-limp" "$DOM" "${LIMP[@]}"; echo "        escondio $nb de la base y $na de los archivos; rojos en los respaldos: $rojos"; }
paciente p1 2 2 99 99; [ $rojos -eq 0 ] && alerta "en la ultima semana solo hay 14 copias de 'base' y tocaban 28"; si $? "esconde una si y una no: LIMITE conocido, los respaldos no lo notan; la limpieza del domingo, si"
cp "$W/quitadas-p1/"* "$RESTIC_REPOSITORY/snapshots/"; cp -r "$RESTIC_REPOSITORY/snapshots" "$W/p1-antes"; corre p1-limp2 "$DOM" "${LIMP[@]}"; si $RC "LIMITE conocido: si antes del domingo las vuelve a poner, no avisa nadie (y no falta nada)"
cp -r "$W/p1" "$W/p1-domingo"
rs snapshots --tag base --json | jq -r 'sort_by(.time)[-3].id' | esconde; corre p1-otra "$T1" "${BASE[@]}"; alerta 'faltan 1 copias'; si $? "y desde ahi ya estan en la lista: esconder una sola se nota"
paciente p2 2 2 0 99; [ $rojos -eq 0 ] && alerta "en la ultima semana solo hay 4 copias de 'archivos' y tocaban 7"; si $? "lo mismo solo con los archivos"
paciente p3 4 9 99 0; [ $rojos -ge 6 ] && alerta ''; si $? "esconde todas menos una al dia: avisa el respaldo, cada dia"
paciente p4 2 2 6 2; [ $rojos -eq 0 ] && [ $RC -eq 0 ]; si $? "LIMITE conocido: 6 de la base y 2 de los archivos por semana, sueltas, no las nota nadie"
paciente p5 2 9 7 0; alerta 'en la ultima semana solo hay 21 copias'; si $? "con 7 de la base ya avisa"
echo "== esconder una semana entera del medio (devolver las listas atras y cortar la cadena de copias)"
# La semana de hace 14 a hace 7 días. Sus dos últimos respaldos se encuentran basura un momento: rojo
# suelto, y la copia sube a ciegas, sin decir cuál era la anterior. Luego la limpieza sale verde. El
# ladrón esconde esa lista, vuelve a poner lo que ella quitó y esconde la semana.
clona hace14 f1; L0=$((DOM - 14 * D)); eval "$(declare -f semana | sed 's/^semana/semana_/; s/seq 0 27/seq 0 26/')"; semana_ $L0
basura; corre f1-b $((L0 + 165 * H + 360)) "${BASE[@]}"; a=$RC; dice ALERTA && a=9; corre f1-a $((L0 + 7 * D - 5400)) "${ARCH[@]}"; dice ALERTA && a=9; sin_basura; [ "$a$RC" = 11 ]; si $? "dos rojos sueltos, sin ALERTA"
cp -r "$RESTIC_REPOSITORY/snapshots" "$W/f1-antes"; corre f1-l1 $L "${LIMP[@]}"; si $RC "y la limpieza de ese domingo, verde"; semana $L; meta > "$W/f1.txt"
awk -v l=$((L - 60)) '$2 == "limpieza" && $3 > l' "$W/f1.txt" | esconde; repone "$W/f1-antes"
meta | awk -v a=$L0 -v l0=$((L0 + 165 * H)) '$2 != "limpieza" && $3 > a && $3 < l0' > "$W/f1-semana.txt"; esconde < "$W/f1-semana.txt"; echo "        escondidas para siempre: $(wc -l < "$W/f1-semana.txt") copias de una semana"
n="$(hay limpieza)"; hueco='no hay copias de (base|archivos) entre el [0-9T:-]* y el'
corre f1-base "$DOM" "${BASE[@]}"; alerta "$hueco" && dice 'La de hoy si quedo guardada'; si $? "avisa el siguiente respaldo de la base"
corre f1-arch "$DOM" "${ARCH[@]}"; alerta "$hueco"; si $? "y el de los archivos"
corre f1-limp "$DOM" "${LIMP[@]}"; alerta "$hueco" && [ "$(hay limpieza)" = "$n" ]; si $? "y la limpieza, que NO escribe una lista que lo de por bueno"
corre f1-base2 "$T1" "${BASE[@]}"; alerta "$hueco"; si $? "y sigue avisando, no sale una sola vez"
# Lo mismo con la semana que corre: rojo suelto y esconder todo lo de antes.
clona sano f2; basura; corre f2-b $((DOM - 600)) "${BASE[@]}"; sin_basura; meta | awk -v l=$L -v m=$((DOM - 700)) '$2 != "limpieza" && $3 > l && $3 < m' | esconde
corre f2 "$DOM" "${BASE[@]}"; alerta "$hueco"; a=$?; corre f2b "$T1" "${BASE[@]}"; [ $a = 0 ] && alerta "$hueco"; si $? "la semana que corre, con un rojo suelto en medio: avisa cada respaldo"
# Y a lo bestia: rojo suelto, y esconder TODO lo de antes, listas incluidas. La que queda parece la primera.
clona sano f8; basura; corre f8-b $((DOM - 600)) "${BASE[@]}"; dice ALERTA; a=$?; sin_basura; esconde < "$W/meta.txt"
corre f8 "$DOM" "${BASE[@]}"; [ $a = 1 ] && alerta 'no hay copias de base antes del'; a=$?; corre f8b "$T1" "${BASE[@]}"; [ $a = 0 ] && alerta 'no hay copias de base antes del'; si $? "rojo suelto y esconder todo lo de antes, tambien las listas: avisa cada respaldo, sin esperar al domingo"
# Y sin cortar nada: una sí y una no, a la vista solo mientras corre la limpieza, y luego escondida también la lista.
clona p1-domingo f3; meta | awk -v l=$((DOM - 60)) '$2 == "limpieza" && $3 > l' | esconde; repone "$W/p1-antes"; for i in "$W/quitadas-p1/"*; do basename "$i"; done | esconde; semana "$DOM"
corre f3-limp $((DOM + 7 * D)) "${LIMP[@]}"; alerta 'en la semana que termina el [0-9-]* solo hay 14 copias'; si $? "la mitad de una semana, puesta solo un rato el domingo: avisa la limpieza siguiente"
corre f3-base $((T1 + 7 * D)) "${BASE[@]}"; si $RC "LIMITE conocido: los respaldos no lo notan"
corre f3-base2 $((T1 + 9 * D)) "${BASE[@]}"; alerta 'la lista de la ultima limpieza es vieja'; si $? "hasta que la lista cumple 16 dias: entonces avisan tambien"
# Con prisa: justo mientras corre el respaldo.
clona sano f4; tail -n 4 "$W/meta.txt" | awk '$2=="base"{print $1}' > "$W/f4.txt"
trampa "[ \"\$1\" != backup ] || while read -r i; do rm -f \"\$RESTIC_REPOSITORY/snapshots/\$i\"; done < '$W/f4.txt'"; corre f4 "$DOM" "${BASE[@]}"; sin_trampa; alerta 'faltan 1 copias'; si $? "esconde las ultimas entre que el respaldo las mira y sube la suya"
clona sano f5; awk -v l=$((DOM - D)) '$3 > l' "$W/meta.txt" | esconde; trampa "[ \"\$1\" != backup ] || { \"$HERR/restic\" \"\$@\"; r=\$?; head -c 300 /dev/urandom > \"\$RESTIC_REPOSITORY/snapshots/$(echo x | sha256sum | cut -c1-64)\"; exit \$r; }"
corre f5 "$DOM" "${BASE[@]}"; sin_trampa; alerta "la copia anterior de 'base'"; si $? "marcha atras de un dia, y basura para que parezca un rojo suelto: dice ALERTA igual"
clona sano f6; trampa "[ \"\$1\" != snapshots ] || [ -e '$W/f6.ya' ] || { : > '$W/f6.ya'; exit 1; }"; corre f6 "$DOM" "${BASE[@]}"; sin_trampa; [ $RC -ne 0 ] && ! dice ALERTA; a=$?; corre f6b "$T1" "${BASE[@]}"; b=$RC; corre f6c $((T1 + 60)) "${LIMP[@]}"; [ "$a$b$RC" = 000 ]; si $? "sin ladron: un fallo de internet al leer es un rojo suelto, y lo siguiente sale verde"
clona sano f7; b=0; for i in 1 2; do mkdir -p "$W/f7q"; QUITADAS="$W/f7q" esconde < "$W/meta.txt"; mv "$W/f7q/"* "$RESTIC_REPOSITORY/snapshots/"; corre "f7-$i" $((DOM + i * 6 * H)) "${BASE[@]}"; [ $RC -eq 0 ] || b=1; done; si $b "LIMITE conocido: lo esconde todo y lo vuelve a poner justo antes de cada trabajo: no lo nota nadie"

echo "== que cada aviso lleve a la parte E, y que la copia de hoy se guarde si se puede"
guia() { grep -F -- "$1" "$G" | grep -q 'parte E'; }
clona sano b1; head -c 300 /dev/urandom > "$RESTIC_REPOSITORY/snapshots/$(echo x | sha256sum | cut -c1-64)"
corre b1 "$DOM" "${BASE[@]}"; [ $RC -ne 0 ] && dice 'no se pudo leer la lista de copias\. La de hoy si quedo guardada' && ! dice inesperada && guia 'no se pudo leer la lista de copias'; si $? "basura en la carpeta de las copias: mensaje de la guia"
[ "$(find "$RESTIC_REPOSITORY/snapshots" -type f | wc -l)" = $(($(wc -l < "$W/meta.txt") + 2)) ]; si $? "y la copia de hoy SI se guardo"
corre b1-limp "$DOM" "${LIMP[@]}"; [ $RC -ne 0 ] && dice 'no se pudo leer la lista de copias' && ! dice inesperada; si $? "la limpieza dice lo mismo"
corre b1-ver "$DOM" "$S/ver-copias.sh"; [ $RC -ne 0 ] && dice 'no se pudo leer la lista de copias' && ! dice inesperada; si $? "y ver las copias"
clona sano b2; head -c 300 /dev/urandom > "$RESTIC_REPOSITORY/snapshots/$(awk '$2=="limpieza"{i=$1} END{print i}' "$W/meta.txt")"
corre b2 "$DOM" "${ARCH[@]}"; [ $RC -ne 0 ] && dice 'La de hoy si quedo guardada'; si $? "una lista tapada con basura: igual"
clona sano b3; rm "$RESTIC_REPOSITORY"/keys/*; corre b3 "$DOM" "${BASE[@]}"; [ $RC -ne 0 ] && dice 'no es la de este almacen.*parte E' && guia 'no es la de este almacen'; si $? "esconde el archivo de llaves: lo dicen el aviso y la guia"
clona sano b4; rm "$RESTIC_REPOSITORY/config"; corre b4 "$DOM" "${BASE[@]}"; [ $RC -ne 0 ] && dice 'no hay almacen de copias.*parte E' && guia 'no hay almacen de copias'; si $? "esconde config"
clona sano b5; echo basura > "$W/x"; for k in "$RESTIC_REPOSITORY"/keys/*; do cat "$W/x" > "$k"; done 2>/dev/null; corre b5 "$DOM" "${BASE[@]}"; [ $RC -ne 0 ] && dice 'FALLA: no .*parte E' && { guia 'no se pudo abrir el almacen'; }; si $? "llaves tapadas con basura"
clona sano b6; rm "$RESTIC_REPOSITORY"/index/*; corre b6 "$DOM" "${BASE[@]}"; [ $RC -ne 0 ] && dice 'La de hoy si quedo guardada' && guia 'guardar-'; si $? "esconde los indices: rojo, y la de hoy guardada y comprobada"
b=0; for i in 2 20 40; do clona sano b7; p="$(find "$RESTIC_REPOSITORY/data" -type f | sort | sed -n "${i}p")"; rm "$p"; corre "b7-$i" "$DOM" "${LIMP[@]}"; [ $RC -ne 0 ] && dice 'parte E' && ! dice inesperada || b=1; done
[ $b = 0 ] && guia '"liberar"' && guia '"revisar"'; si $? "esconde un bulto: la limpieza avisa y la guia explica 'FALLA en \"liberar\"'"
tapar() { local n; n="$(stat -c %s "$1")"; chmod u+w "$1"; head -c "$n" /dev/urandom > "$1"; }
clona sano b8; find "$RESTIC_REPOSITORY/data" -type f | while read -r p; do tapar "$p"; done; corre b8 "$DOM" "${BASE[@]}"; [ $RC -ne 0 ] && dice 'no cuentes con ella' && ! dice 'si quedo guardada'; si $? "todos los bultos tapados: no dice que la de hoy sirve, porque no sirve"
# Un bulto de datos tapado con basura del mismo tamaño: solo se nota al leerlo entero.
# Como en un almacén de verdad: un bulto lleno (16 MB) que solo tiene datos de una copia. "liberar"
# no lo toca y a él solo llega la lectura por cuartas partes. Cualquier rojo cuenta; sale cuál fue.
clona sano b9; cp -r "$W/datos" "$W/grandes"; head -c 48000000 /dev/urandom > "$W/grandes/grande.bin"
corre b9-antes $((DOM - 60)) env DATOS="$W/grandes" "${BASE[@]}"; [ $RC -eq 0 ] || echo "  MAL b9-antes"
p="$(find "$RESTIC_REPOSITORY/data" -type f -printf '%s %p\n' | sort -n | tail -n 1 | cut -d' ' -f2-)"
[ "$(stat -c %s "$p")" -gt 16000000 ] && tapar "$p"; b=''
for i in 0 7 14 21; do clona b9 b9x; corre "b9-$i" $((DOM + i * D)) env PRIMERA_LIMPIEZA=si "${LIMP[@]}"
  if [ $RC -eq 0 ]; then b="$b verde"; else dice 'parte E' || b="$b sin-guia"; b="$b $(sed -n 's/^FALLA en "\(.*\)".*/\1/p' "$W/reg/b9-$i.log")"; fi; done
[ "$(tr ' ' '\n' <<<"$b" | sort | tr -d '\n')" = revisarverdeverdeverde ]; si $? "un bulto tapado con basura del mismo tamaño: LIMITE conocido, lo nota uno de cada cuatro domingos:$b"

echo "== con la contraseña ademas: copias fabricadas"
corre v0 "$DOM" env RESTIC_REPOSITORY="$W/sano" "$S/ver-copias.sh"; v0="$(grep 'La mas vieja' "$W/reg/v0.log")"
clona sano q1; awk -v l=$((DOM - 20 * D)) '$2 != "limpieza" && $3 < l' "$W/meta.txt" | esconde
for t in base archivos; do rs backup -q --host respaldo --tag $t --time "$(awk -v t=$t '$2==t{print $3; exit}' "$W/meta.txt" | { read -r x; f "$x"; })" "$W/datos" >/dev/null 2>&1; done
mkdir "$W/lista"; meta | awk '$2 != "limpieza"{print $1}' | LC_ALL=C sort > "$W/lista/lista.txt"; rs backup -q --host respaldo --tag limpieza --time "$(f $((DOM - 1200)))" "$W/lista" >/dev/null 2>&1
corre q1-base $((DOM - 600)) "${BASE[@]}"; a=$RC; corre q1-arch $((DOM - 500)) "${ARCH[@]}"; b=$RC; corre q1-limp "$DOM" "${LIMP[@]}"; [ "$a$b$RC" = 000 ]; si $? "LIMITE conocido: los tres trabajos salen en verde"
corre q1-ver "$DOM" "$S/ver-copias.sh"; v1="$(grep 'La mas vieja' "$W/reg/q1-ver.log")"; sin() { awk '{print $5, $8}' <<<"$1"; }
[ "$(sin "$v0")" = "$(sin "$v1")" ] && [ "$v0" != "$v1" ] && grep -qE 'base [0-9-]{10} \([0-9a-f]{8}\), archivos [0-9-]{10} \([0-9a-f]{8}\)$' <<<"$v0"; si $? "la fecha del papel es la misma, pero el numero no"

echo "== el rescate (bucket con versiones, llave que no puede borrar)"
MINIO_ROOT_USER=raiz MINIO_ROOT_PASSWORD=raizraiz minio server "$W/minio" --address "127.0.0.1:$PM" --quiet >"$W/minio.log" 2>&1 & procesos+=($!)
sleep 4; export MC_CONFIG_DIR="$W/mc"
{ mc alias set m "http://127.0.0.1:$PM" raiz raizraiz; mc mb --with-lock m/copias; mc retention set --default COMPLIANCE 30d m/copias; mc admin user add m llaveb2 llaveb2secreta
  echo '{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Action":["s3:ListBucket","s3:ListBucketVersions","s3:GetBucketLocation","s3:GetObject","s3:GetObjectVersion","s3:PutObject","s3:DeleteObject"],"Resource":["arn:aws:s3:::copias","arn:aws:s3:::copias/*"]}]}' > "$W/b2.json"
  mc admin policy create m b2 "$W/b2.json"; mc admin policy attach m b2 --user llaveb2; mc mirror --quiet "$W/sano" m/copias; } >"$W/mc.log" 2>&1; si $? "montaje"
export B2_PUNTO="http://127.0.0.1:$PM" B2_REGION=us-east-1 B2_BUCKET=copias B2_LLAVE_ID=llaveb2 B2_LLAVE_SECRETA=llaveb2secreta; export RESTIC_REPOSITORY="s3:$B2_PUNTO/copias"
real() { local n="$1"; shift; env RUNNER_TEMP="$W/tmp" "$@" >"$W/reg/$n.log" 2>&1; RC=$?; N="$n"; }
real r-base "${BASE[@]}"; a=$RC; real r-arch "${ARCH[@]}"; b=$RC; real r-limp "${LIMP[@]}"; [ "$a$b$RC" = 000 ]; si $? "un domingo normal"
BUENA="$(sed -n 's/.*hora buena para un rescate: //p' "$W/reg/r-limp.log")"; sleep 2
corre r-ver0 "$(date +%s)" "$S/ver-copias.sh"; v0="$(grep 'La mas vieja' "$W/reg/r-ver0.log")"; quedan="$(grep -c ' UTC$' "$W/reg/r-ver0.log")"
r3() { AWS_ACCESS_KEY_ID=$B2_LLAVE_ID AWS_SECRET_ACCESS_KEY=$B2_LLAVE_SECRETA rs "$@"; }
r3 snapshots --json | jq -r 'sort_by(.time)[] | "\(.id) \(.tags[0])"' | awk '$2 != "limpieza" && !visto[$2]++ {next} {print "l/copias/snapshots/" $1}' > "$W/tapar.txt"
MC_CONFIG_DIR="$W/mcl" mc alias set l "http://127.0.0.1:$PM" llaveb2 llaveb2secreta >/dev/null 2>&1; MC_CONFIG_DIR="$W/mcl" xargs -n 50 mc rm --quiet < "$W/tapar.txt" >/dev/null 2>&1
[ "$(r3 snapshots --json | jq length)" = 2 ]; si $? "el ladron esconde todo menos la primera de cada tipo, y las listas"
real r-rojo "${BASE[@]}"; alerta 'no esta la lista.*la copia anterior'; si $? "el siguiente respaldo avisa"; real r-rojo2 "${BASE[@]}"; alerta 'no esta la lista'; si $? "y el de despues tambien"
sleep 2; MALA="$(date -u +%FT%TZ)"; sleep 1
real r-mala "$S/rescatar-escondidos.sh" "$MALA" "$W/r-mala"; [ $RC -ne 0 ] && dice 'trae 3 copias de base' && dice 'INCOMPLETO: no viene la lista' && dice 'limpieza ANTERIOR' && ! dice 'entero y completo'; si $? "rescate con una hora de despues del sabotaje: dice que trae 3 y que esta INCOMPLETO"
real r-buena "$S/rescatar-escondidos.sh" "$BUENA" "$W/r-buena"; [ $RC -eq 0 ] && dice 'entero y completo'; si $? "rescate con la hora que dejo escrita la ultima limpieza buena: completo"
sed -n 's/^\(trae .*\)/        \1/p' "$W/reg/r-buena.log"
[ "$(($(sed -n 's/^trae \([0-9]*\) copias.*/\1/p' "$W/reg/r-buena.log" | paste -sd+)))" = $((quedan - $(RESTIC_REPOSITORY="$W/r-buena" hay limpieza))) ]; si $? "y dice cuantas trae: las mismas que habia"
real r-otra "$S/rescatar-escondidos.sh" "$BUENA" "$W/r-buena"; [ $RC -ne 0 ] && dice 'ya existe la carpeta'; si $? "no mezcla dos rescates en la misma carpeta"
real r-hora "$S/rescatar-escondidos.sh" "ayer por la tarde" "$W/r-x"; [ $RC -ne 0 ] && dice 'no entiendo la hora'; si $? "una hora mal escrita: lo dice"
# Otras formas de quedar incompleto, con la lista a la vista.
env MC_CONFIG_DIR="$W/mc" mc mb --with-lock m/copias2 >/dev/null 2>&1; clona sano r4; awk -v l=$((DOM - 3 * D)) '$3 > l' "$W/meta.txt" | esconde; mc mirror --quiet "$W/r4" m/copias2 >/dev/null 2>&1
raiz() { real "$1" env B2_BUCKET="$2" B2_LLAVE_ID=raiz B2_LLAVE_SECRETA=raizraiz "$S/rescatar-escondidos.sh" "$(date -u +%FT%TZ)" "$W/$1"; }
sleep 1; raiz r-nuevas copias2; [ $RC -ne 0 ] && dice 'INCOMPLETO: la copia mas nueva de'; si $? "faltan las de los ultimos 3 dias: INCOMPLETO"
mc mb m/copias3 >/dev/null 2>&1; clona sano r5; awk '$2 == "base"' "$W/meta.txt" | sed -n 10p | esconde; mc mirror --quiet "$W/r5" m/copias3 >/dev/null 2>&1
sleep 1; raiz r-una copias3; [ $RC -ne 0 ] && dice 'INCOMPLETO: faltan 1 copias'; si $? "falta una sola de la lista: INCOMPLETO"
mc mb m/copias4 >/dev/null 2>&1; clona sano r6; find "$RESTIC_REPOSITORY/data" -type f -size +200k | head -n 1 | while read -r p; do tapar "$p"; done; mc mirror --quiet "$W/r6" m/copias4 >/dev/null 2>&1
sleep 1; raiz r-tapado copias4; [ $RC -ne 0 ] && dice 'lo rescatado no esta entero'; si $? "un bulto tapado con basura del mismo tamaño: el rescate lee todo y lo nota"
mc mb m/copias5 >/dev/null 2>&1; mc mirror --quiet "$W/sano" m/copias5 >/dev/null 2>&1
sleep 1; raiz r-sabado copias5; [ $RC -eq 0 ] && dice 'entero y completo'; si $? "con la hora de justo antes de una limpieza (el sabado que dice la guia): completo"
# Como sigue la guía: 1 y 2 en rojo una vez por los días que faltan, luego verdes; el 3 con su casilla.
clona r-buena r7; Z=$(($(date +%s) + 3 * D)); corre g1 $Z "${BASE[@]}"; a=1; alerta 'la copia anterior' && a=0; corre g1b $((Z + 60)) "${BASE[@]}"; [ "$a$RC" = 00 ]; si $? "tras el rescate: el 1 avisa una vez de los dias que faltan y luego sale verde"
corre g2 $((Z + 120)) "${ARCH[@]}"; corre g2b $((Z + 180)) "${ARCH[@]}"; si $RC "y el 2"
corre g3 $((Z + 240)) env PRIMERA_LIMPIEZA=si "${LIMP[@]}"; a=$RC; corre g3b $((Z + 7 * D)) "${BASE[@]}"; corre g3c $((Z + 300)) "${LIMP[@]}"; [ "$a$RC" = 00 ]; si $? "el 3 con su casilla, y la siguiente limpieza sin ella"
clona r-buena r8; Z=$(($(date +%s) + 40 * D)); corre h1 $Z "${BASE[@]}"; corre h1b $((Z + 60)) "${BASE[@]}"; alerta 'la lista de la ultima limpieza es vieja'; a=$?; corre h2 $((Z + 120)) "${ARCH[@]}"; corre h3 $((Z + 240)) env PRIMERA_LIMPIEZA=si "${LIMP[@]}"; b=$RC; corre h4 $((Z + 6 * H)) "${BASE[@]}"
[ "$a$b$RC" = 000 ]; si $? "si se descubrio tarde (40 dias): el 1 y el 2 avisan de la lista vieja hasta que el 3 corre con su casilla"

if [ "${DIAS:-80}" -gt 0 ]; then
echo "== vida normal: ${DIAS:-80} dias con el horario de verdad"
unset B2_PUNTO B2_REGION B2_BUCKET B2_LLAVE_ID B2_LLAVE_SECRETA
export RESTIC_REPOSITORY="$W/vida"; corridas=0; falsas=0; previstas=0; rojos=0
mira() { corridas=$((corridas + 1)); [ $RC -eq 0 ] || { falsas=$((falsas + 1)); echo "  FALSA ALARMA $1: $(grep -aE 'ALERTA|FALLA' "$W/reg/$1.log" | head -2 | cut -c1-200)"; }; }
prevista() { corridas=$((corridas + 1)); if alerta "$2"; then previstas=$((previstas + 1)); else falsas=$((falsas + 1)); echo "  MAL: se esperaba ALERTA en $1"; fi; }
# Empieza un miércoles a las 15:00, a mano, y termina ayer.
hoy=$(($(date +%s) / D * D)); d0=$((hoy - ${DIAS:-80} * D)); while [ "$(date -u -d "@$d0" +%u)" != 3 ]; do d0=$((d0 - D)); done; t0=$((d0 + 15 * H))
corre v-sin $t0 "${BASE[@]}"; [ $RC -ne 0 ] && dice 'no hay almacen'; si $? "sin casilla y sin almacen: no lo crea"
nuevo
trampa "[ \"\$1\" != snapshots ] || [ -e '$W/v1.ya' ] || { : > '$W/v1.ya'; exit 1; }"; cp -r "$W/vida" "$W/estreno"; export RESTIC_REPOSITORY="$W/estreno"
corre v-0 $((t0 + 60)) env CREAR_ALMACEN=si "${BASE[@]}"; sin_trampa; [ $RC -ne 0 ] && ! dice ALERTA; a=$?; corre v-0b $((t0 + 90)) env CREAR_ALMACEN=si "${BASE[@]}"; [ "$a$RC" = 00 ]; si $? "la primera de todas con un corte de internet: rojo suelto, y otra vez con su casilla sale verde"; export RESTIC_REPOSITORY="$W/vida"
corre v-1 $((t0 + 60)) env CREAR_ALMACEN=si "${BASE[@]}"; mira v-1; corre v-2 $((t0 + 300)) env PRIMERA_VEZ=si "${ARCH[@]}"; mira v-2; corre v-3 $((t0 + 600)) env PRIMERA_LIMPIEZA=si "${LIMP[@]}"; mira v-3
d=-1; dom=0
while d=$((d + 1)); t=$((d0 + d * D)); [ $t -lt "$hoy" ]; do
  for h in 0 6 12 18; do
    b=$((t + h * H + 1380)); [ $b -gt $((t0 + 600)) ] || continue
    # GitHub arranca tarde a menudo: hasta 50 minutos, distinto cada vez.
    b=$((b + (d * 7 + h * 13) % 50 * 60))
    case "$d-$h" in
      9-12|24-0|33-18|33-0) ;;                                          # corridas canceladas, sueltas
      12-12) env AHORA_FALSO=$b RESTIC_HORA="$(f $b)" PATH="$W/falso:$PATH" RUNNER_TEMP="$W/tmp" timeout -s KILL 0.3 "${BASE[@]}" >/dev/null 2>&1; rm -rf "$W/tmp/"*; rs unlock --remove-all >/dev/null 2>&1 ;;   # se corta de golpe
      27-6|27-12|27-18|28-0) ;;                                          # un dia entero sin GitHub
      33-6) trampa "[ \"\$1\" != snapshots ] || [ -e '$W/v33' ] || { : > '$W/v33'; exit 1; }"; corre v-b33 $b "${BASE[@]}"; sin_trampa; corridas=$((corridas + 1))   # internet, justo tras una corrida perdida
            [ $RC -ne 0 ] && ! dice ALERTA && rojos=1 ;;
      28-6) corre v-b28 $b "${BASE[@]}"; prevista v-b28 "la copia anterior de 'base' es de hace" ;;
      *) corre "v-b$d-$h" $b "${BASE[@]}"; mira "v-b$d-$h" ;;
    esac
    [ "$d-$h" != 20-12 ] || { corre v-rep $((b + 900)) "${BASE[@]}"; mira v-rep; corre v-rep2 $((b + 1200)) "${ARCH[@]}"; mira v-rep2; }   # a mano, otra vez
    if [ $h = 6 ]; then a=$((t + 7 * H + 2820 + (d * 11) % 50 * 60)); case $d in
      5|15|16) ;;                                                         # un dia suelto, y dos seguidos, sin los archivos
      17) corre v-a17 $a "${ARCH[@]}"; prevista v-a17 "la copia anterior de 'archivos' es de hace" ;;
      *) corre "v-a$d" $a "${ARCH[@]}"; mira "v-a$d" ;; esac; fi
    if [ "$(date -u -d "@$t" +%u)" = 7 ]; then
      [ $h != 6 ] || dom=$((dom + 1)); l=$((t + 9 * H + 1020))
      case "$dom-$h" in
        4-6) echo "        (domingo 4: la limpieza no corre)" ;;
        6-6) printf '#!/usr/bin/env bash\n[ "$1" != prune ] || { kill -9 $PPID; exit 1; }\nexec "%s" "$@"\n' "$HERR/restic" > "$W/falso/restic"; chmod +x "$W/falso/restic"   # se corta a media faena
             corre v-corte $l "${LIMP[@]}" 2>/dev/null; rm "$W/falso/restic"; rm -rf "$W/tmp/"*; rs unlock --remove-all >/dev/null 2>&1; [ $RC -ne 0 ] || echo "  MAL: no se corto" ;;
        8-12) corre v-tarde $((b + 1200)) "${LIMP[@]}"; mira v-tarde ;;   # la limpieza corre 4 horas tarde
        8-6) ;;
        *-6) corre "v-l$dom" $l "${LIMP[@]}"; mira "v-l$dom" ;;
      esac
    fi
  done
done
[ $falsas = 0 ] && [ $corridas -gt $((d * 4)) ]; si $? "$corridas corridas en $d dias, $dom domingos: ninguna falsa alarma"
[ $previstas = $((d > 28 ? 2 : d > 17 ? 1 : 0)) ]; si $? "y $previstas ALERTAS previstas, una sola vez cada una: un dia entero sin la base, dos seguidos sin los archivos (el aviso explica que puede ser eso)"
[ $rojos = $((d > 33 ? 1 : 0)) ]; si $? "un fallo de internet: un rojo suelto sin ALERTA, y nada despues"
corre v-ver "$hoy" "$S/ver-copias.sh"; grep -q "La mas vieja: base $(date -u -d "@$d0" +%F) .*archivos $(date -u -d "@$d0" +%F) " "$W/reg/v-ver.log"; si $? "la mas vieja sigue siendo la del primer dia"
fi
[ -z "$(ls -A "$W/tmp")" ]; si $? "no queda ninguna carpeta de trabajo sin borrar"
echo; echo "ATAQUES: $bien bien, $mal mal"; [ "$mal" -eq 0 ]
