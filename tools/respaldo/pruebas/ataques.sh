#!/usr/bin/env bash
# =====================================================================
# ataques.sh — ¿se nota cuando alguien esconde copias? ¿Y salen alarmas
# falsas en la vida normal? Todo local y con las fechas simuladas.
#   HERR=<carpeta con restic, rclone, minio y mc>  ./ataques.sh
#   DIAS=80   días de vida normal (0 = saltarla)
#   PUERTO_ATAQUES=19390  usa ese puerto y los cuatro siguientes
#   GUIONES=<carpeta>  otra versión de repo-privado (para ver que las escenas la atrapan)
# Como root: las del disco lleno montan uno de memoria, chico.
# Usa los guiones de repo-privado sin cambiar, salvo revisar-llave-b2.sh, que
# pregunta a Backblaze (se prueba en correr.sh). Lo que se guarda es de juguete.
# Esconder un objeto de snapshots/ es, para restic, que ya no está: en las
# escenas de carpeta se borra; en las del rescate se esconde de verdad (MinIO).
# Una carpeta no guarda lo escondido como el bucket: "esconde" lo apunta en
# CARPETA.escondido, con la hora de la copia, que es donde lo cuenta comun.sh
# para las casillas.
# =====================================================================
set -u
AQUI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
: "${HERR:?}"; export PATH="$HERR:$PATH" LC_ALL=C.UTF-8 TZ=UTC
unset HTTP_PROXY http_proxy AHORA_FALSO; export NO_PROXY=127.0.0.1 no_proxy=127.0.0.1
W="$(mktemp -d "${PRUEBA_TMP:-/tmp}/resp-ataques.XXXXXX")"; mkdir -p "$W/reg" "$W/tmp" "$W/falso" "$W/datos"
PM=${PUERTO_ATAQUES:-19390}; bien=0; mal=0; procesos=()
limpiar() { for p in "${procesos[@]}"; do kill "$p" 2>/dev/null; done; ! mountpoint -q "$W/chico" || umount "$W/chico"; [ "${GUARDAR:-no}" = si ] || rm -rf "$W"; }
trap limpiar EXIT
# Si sale mal, enseña el final de los tres últimos registros: algunas escenas dependen de la hora, y repetirla puede salir bien.
si() { if [ "$1" -eq 0 ]; then bien=$((bien + 1)); echo "  bien  $2"; else mal=$((mal + 1)); echo "  MAL   $2"; ultimos_registros; fi; }
ultimos_registros() { local r; find "$W/reg" -type f -printf '%T@ %p\n' | sort -rn | sed -n '1,3s/^[^ ]* //p' | while IFS= read -r r; do echo "        --- ${r##*/}"; tail -n 6 "$r" | cut -c1-300 | sed 's/^/        /'; done; }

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
head -c 300000 /dev/urandom > "$W/datos/fijo.bin"; echo hola > "$W/datos/nota.txt"; echo 'select 1;' > "$W/datos/datos.sql"; echo '{}' > "$W/datos/resumen.json"; export DATOS="$W/datos"
S="$W/repo/scripts"; BASE=("$S/mini.sh" base); ARCH=("$S/mini.sh" archivos); LIMP=("$S/limpiar.sh")
rs() { RESTIC_PASSWORD="$RESTIC_CLAVE" restic "$@"; }
f() { date -u -d "@$1" '+%F %T'; }
corre() { # corre NOMBRE HORA(segundos) programa... -> RC y su registro. Con VAR=valor delante, igual.
  local n="$1" t="$2"; shift 2
  env AHORA_FALSO="$t" RESTIC_HORA="$(f "$t")" PATH="$W/falso:$PATH" RUNNER_TEMP="$W/tmp" "$@" >"$W/reg/$n.log" 2>&1; RC=$?; N="$n"; }
dice() { grep -qE -- "$1" "$W/reg/$N.log"; }
alerta() { [ "$RC" -ne 0 ] && dice "ALERTA: $1"; }
copia() { # copia ETIQUETA HORA [opciones]: directa, la misma orden que usa "guardar"
  mkdir -p "$W/d"; cp -r "$W/datos/." "$W/d/"; head -c 20000 /dev/urandom > "$W/d/cambia.bin"
  rs backup -q --host respaldo --tag "$1" --group-by host,tags --time "$(f "$2")" "${@:3}" "$W/d" >/dev/null 2>&1 || echo "  MAL copia $1"; }
nuevo() { rs init -q; RESTIC_PASSWORD="$RESTIC_CLAVE" python3 "$AQUI/llave-ligera.py" "$RESTIC_REPOSITORY" 2>/dev/null || echo "        (sin python cryptography: ira mucho mas despacio)"; }
clona() { rm -rf "${W:?}/$2" "$W/$2.escondido"; cp -r "$W/$1" "$W/$2"; [ ! -d "$W/$1.escondido" ] || cp -a "$W/$1.escondido" "$W/$2.escondido"; export RESTIC_REPOSITORY="$W/$2"; }
meta() { rs snapshots --json | jq -r 'sort_by(.time)[] | "\(.id) \(.tags[0]) \(.time[0:19] + "Z" | fromdate)"'; }
debajo() { mkdir -p "$RESTIC_REPOSITORY.escondido"; : > "$RESTIC_REPOSITORY.escondido/$1"; [ -z "${2:-}" ] || touch -d "@$2" "$RESTIC_REPOSITORY.escondido/$1"; }   # debajo NOMBRE [HORA]: queda escondido, subido a esa hora
esconde() { local i t; mkdir -p "$W/quitadas"; while read -r i _ t; do mv "$RESTIC_REPOSITORY/snapshots/$i" "${QUITADAS:-$W/quitadas}/"; debajo "$i" "$t"; done; }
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
pri=(--exclude /primera-de-todas)   # las dos primeras, como las deja la casilla "primera vez"
for d in $(seq 73 -1 15); do copia base $((DOM - d * D)) "${pri[@]}"; copia archivos $((DOM - d * D + H)) "${pri[@]}"; pri=(); done
for k in 3 2 1; do copia base $((DOM - 14 * D - k * 6 * H)); done   # el último día, cada 6 horas
corre l0-casilla $((DOM - 14 * D)) env PRIMERA_LIMPIEZA=si "${LIMP[@]}"; alerta ".*solo hay [0-9]* copias de 'base' y tocaban 28, sin que lo explique un hueco ya avisado" && dice 'la casilla no sirve' && [ "$(hay limpieza)" = 0 ]; si $? "este almacen se fabrico con una copia al dia: su primera limpieza no la acepta la casilla"
corre l0 $((DOM - 14 * D)) env PRIMERA_LIMPIEZA=si ACEPTAR_FALTAN=si "${LIMP[@]}"; [ $RC -eq 0 ] && dice 'ACEPTADO A MANO' && dice 'La copia mas vieja que se ve: base'; si $? "y a mano, como haria quien ayuda, si: dice que se acepto y cual es la mas vieja"
cp -r "$W/sano" "$W/hace14"; semana $((DOM - 14 * D)); corre l1 $((DOM - 7 * D)) "${LIMP[@]}"; si $RC "segunda limpieza"
cp -r "$W/sano" "$W/hace7"; semana $((DOM - 7 * D))
meta > "$W/meta.txt"; L=$((DOM - 7 * D)); T1=$((DOM + 3 * H + 360))
echo "        copias a la vista: $(wc -l < "$W/meta.txt")"

echo "== solo con la llave de Backblaze"
clona sano c0; corre c0-base $((DOM - 600)) "${BASE[@]}"; a=$RC; corre c0-arch $((DOM - 500)) "${ARCH[@]}"; b=$RC; corre c0-limp "$DOM" "${LIMP[@]}"
[ "$a$b$RC" = 000 ]; si $? "control: sin ladron, los tres en verde"
clona sano a1; awk -v l=$L '$3 > l' "$W/meta.txt" | esconde; n="$(hay limpieza)"
corre a1-limp0 "$DOM" "${LIMP[@]}"; alerta 'en la ultima semana solo hay 0 copias' && [ "$(hay limpieza)" = "$n" ]; si $? "esconde todo lo de despues de la lista: la limpieza avisa y NO escribe una lista que lo de por bueno"
corre a1-base "$DOM" "${BASE[@]}"; alerta "no hay copias de base entre el [0-9T:-]* y el [0-9T:-]* UTC \\(1[67][0-9] horas; toca una cada 6\\)" && dice 'La de hoy si quedo guardada: se bajo otra vez'; si $? "y ya antes aviso el respaldo de la base, guardando la de hoy"
corre a1-arch "$DOM" "${ARCH[@]}"; alerta "no hay copias de archivos entre el"; si $? "y el de los archivos"
corre a1-base2 "$T1" "${BASE[@]}"; alerta 'en la ultima semana solo hay 2 copias'; si $? "y no sale una sola vez: la siguiente del 1 tambien"
grep -q 'aunque la siguiente' "$W/reg/a1-base.log" && grep -qi 'ALERTA. nunca' "$G"; si $? "lo dicen el aviso y la guia"
corre a1-limp "$T1" "${LIMP[@]}"; alerta 'en la ultima semana solo hay 2 copias' && [ "$(hay limpieza)" = "$n" ]; si $? "la limpieza sigue avisando"
for n in 1 2 5 14; do   # el almacen vuelve a estar como hace N dias
  if [ $n = 14 ]; then clona hace7 "m$n"; meta | awk -v l=$((DOM - 14 * D)) '$3 > l' | esconde; else clona sano "m$n"; awk -v l=$((DOM - n * D)) '$3 > l' "$W/meta.txt" | esconde; fi
  corre "m$n-base" "$DOM" "${BASE[@]}"; a=1; alerta '(no hay copias de base entre el|faltan)' && a=0; corre "m$n-arch" "$DOM" "${ARCH[@]}"; b=1; alerta '' && b=0
  corre "m$n-limp" "$DOM" "${LIMP[@]}"; c=1; alerta '' && c=0
  if [ $n = 1 ]; then corre m1-base2 "$T1" "${BASE[@]}"; [ "$a$b$c$RC" = 0110 ]; si $? "marcha atras de 1 dia: avisa el 1 una sola vez (LIMITE conocido: por eso una ALERTA nunca es un rojo suelto)"
  else [ "$a$b$c" = 000 ]; si $? "marcha atras de $n dias: avisan los tres"; fi
done
clona sano a4; awk '$2 != "limpieza" && !visto[$2]++ {next} 1' "$W/meta.txt" | esconde; corre a4 "$DOM" "${BASE[@]}"; alerta "no esta la lista.*ademas, no hay copias de base entre el"; a=$?; corre a4b "$T1" "${BASE[@]}"; [ $a = 0 ] && alerta 'no esta la lista'; si $? "esconde todo menos la primera de cada tipo, y las listas: avisa el siguiente respaldo, no el domingo, y sigue avisando"
# El ladrón paciente: va detrás de cada trabajo durante una semana entera.
paciente() { # paciente NOMBRE CADA_CUANTAS_BASE CADA_CUANTOS_DIAS TOPE_BASE TOPE_ARCH: esconde la que ya no es la última
  local k t nb=0 na=0 x; clona hace7 "$1"; rojos=0; mkdir "$W/quitadas-$1"
  for k in $(seq 0 27); do t=$((L + 3 * H + 360 + k * 6 * H))
    corre "$1-b$k" $t "${BASE[@]}"; [ $RC -eq 0 ] || rojos=$((rojos + 1))
    if [ $((k % $2)) -ne 0 ] && [ $nb -lt "$4" ]; then x="$(rs snapshots --tag base --json | jq -r 'sort_by(.time)[-1].id')"; echo "$x" | QUITADAS="$W/quitadas-$1" esconde; nb=$((nb + 1)); fi
    if [ $((k % 4)) -eq 3 ]; then corre "$1-a$k" $((L + D - 5400 + (k / 4) * D)) "${ARCH[@]}"; [ $RC -eq 0 ] || rojos=$((rojos + 1))
      if [ $((k / 4 % $3)) -ne 0 ] && [ $na -lt "$5" ]; then x="$(rs snapshots --tag archivos --json | jq -r 'sort_by(.time)[-1].id')"; echo "$x" | QUITADAS="$W/quitadas-$1" esconde; na=$((na + 1)); fi; fi
  done; corre "$1-limp" "$DOM" "${LIMP[@]}"; echo "        escondio $nb de la base y $na de los archivos; rojos en los respaldos: $rojos"; }
paciente p1 2 2 99 99; [ $rojos -gt 0 ] && alerta "en la ultima semana solo hay 14 copias de 'base' y tocaban 28"; si $? "esconde una si y una no: avisan los respaldos esa misma semana, y la limpieza"
cp "$W/quitadas-p1/"* "$RESTIC_REPOSITORY/snapshots/"; cp -r "$RESTIC_REPOSITORY/snapshots" "$W/p1-antes"; corre p1-limp2 "$DOM" "${LIMP[@]}"; si $RC "si antes del domingo las vuelve a poner, no avisa nadie (y no falta nada)"
cp -r "$W/p1" "$W/p1-domingo"
rs snapshots --tag base --json | jq -r 'sort_by(.time)[-3].id' | esconde; corre p1-otra "$T1" "${BASE[@]}"; alerta 'faltan al menos 1 copias'; si $? "y desde ahi ya estan en la lista: esconder una sola se nota"
paciente p2 2 2 0 99; alerta "en la ultima semana solo hay 4 copias de 'archivos' y tocaban 7"; si $? "lo mismo solo con los archivos"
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
clona p1-domingo f3; meta | awk -v l=$((DOM - 60)) '$2 == "limpieza" && $3 > l' | esconde; repone "$W/p1-antes"; for i in "$W/quitadas-p1/"*; do basename "$i"; done | esconde; cp -r "$W/f3" "$W/f3b"; semana "$DOM"
corre f3-limp $((DOM + 7 * D)) "${LIMP[@]}"; alerta 'en la semana que termina el [0-9-]* solo hay 14 copias'; si $? "la mitad de una semana, puesta solo un rato el domingo: avisa la limpieza siguiente"
clona f3b f3c; corre f3-base "$T1" "${BASE[@]}"; alerta 'en la ultima semana solo hay 1[45] copias'; si $? "y sin esperar al domingo, el primer respaldo"
# Con prisa: justo mientras corre el respaldo.
clona sano f4; tail -n 4 "$W/meta.txt" | awk '$2=="base"{print $1}' > "$W/f4.txt"
trampa "[ \"\$1\" != backup ] || while read -r i; do rm -f \"\$RESTIC_REPOSITORY/snapshots/\$i\"; done < '$W/f4.txt'"; corre f4 "$DOM" "${BASE[@]}"; sin_trampa; alerta 'faltan al menos 1 copias'; si $? "esconde las ultimas entre que el respaldo las mira y sube la suya"
clona sano f5; awk -v l=$((DOM - D)) '$3 > l' "$W/meta.txt" | esconde; trampa "[ \"\$1\" != backup ] || { \"$HERR/restic\" \"\$@\"; r=\$?; head -c 300 /dev/urandom > \"\$RESTIC_REPOSITORY/snapshots/$(echo x | sha256sum | cut -c1-64)\"; exit \$r; }"
corre f5 "$DOM" "${BASE[@]}"; sin_trampa; alerta "no hay copias de base entre el"; si $? "marcha atras de un dia, y basura para que parezca un rojo suelto: dice ALERTA igual"
clona sano f6; trampa "[ \"\$1\" != snapshots ] || [ -e '$W/f6.ya' ] || { : > '$W/f6.ya'; exit 1; }"; corre f6 "$DOM" "${BASE[@]}"; sin_trampa; [ $RC -ne 0 ] && ! dice ALERTA; a=$?; corre f6b "$T1" "${BASE[@]}"; b=$RC; corre f6c $((T1 + 60)) "${LIMP[@]}"; [ "$a$b$RC" = 000 ]; si $? "sin ladron: un fallo de internet al leer es un rojo suelto, y lo siguiente sale verde"
clona sano f7; b=0; for i in 1 2; do mkdir -p "$W/f7q"; QUITADAS="$W/f7q" esconde < "$W/meta.txt"; mv "$W/f7q/"* "$RESTIC_REPOSITORY/snapshots/"; corre "f7-$i" $((DOM + i * 6 * H)) "${BASE[@]}"; [ $RC -eq 0 ] || b=1; done; si $b "LIMITE conocido: lo esconde todo y lo vuelve a poner justo antes de cada trabajo: no lo nota nadie"

echo "== actuar MIENTRAS corre la limpieza (entre cada uno de sus pasos)"
# Las N mas nuevas de un tipo, escondidas solo mientras corre la limpieza; luego vuelve a poner la ultima.
ultimas() { meta | awk -v t="$1" '$2 == t' | tail -n "$2"; }
clona sano h1; ultimas base 6 > "$W/h1.txt"; mkdir "$W/h1q"; QUITADAS="$W/h1q" esconde < "$W/h1.txt"; n="$(hay limpieza)"
corre h1-limp "$DOM" "${LIMP[@]}"; alerta "la copia mas nueva de 'base' es del [0-9T:-]* UTC, de hace" && [ "$(hay limpieza)" = "$n" ] && grep -q "la copia mas nueva de ... es del" "$G"; si $? "esconde las 6 mas nuevas de la base: la limpieza avisa y NO escribe la lista"
cp "$W/h1q/$(tail -n 1 "$W/h1.txt" | cut -d' ' -f1)" "$RESTIC_REPOSITORY/snapshots/"; corre h1-base "$T1" "${BASE[@]}"; alerta 'faltan al menos 1 copias'; a=$?; corre h1-base2 $((T1 + 6 * H)) "${BASE[@]}"; [ $a = 0 ] && alerta 'faltan al menos 1 copias'; si $? "y si luego pone solo la ultima, avisa cada respaldo"
for x in "base 2" "base 1" "archivos 2"; do t="${x% *}"; k="${x#* }"   # tan pocas que la limpieza no lo puede saber
  clona sano h2; ultimas "$t" "$k" > "$W/h2.txt"; rm -rf "$W/h2q"; QUITADAS="$W/h2q" bash -c 'mkdir -p "$QUITADAS"'; QUITADAS="$W/h2q" esconde < "$W/h2.txt"; corre h2-limp "$DOM" "${LIMP[@]}"; a=$RC
  cp -r "$W/h2" "$W/h2n"; cp "$W/h2q/$(tail -n 1 "$W/h2.txt" | cut -d' ' -f1)" "$RESTIC_REPOSITORY/snapshots/"; corre h2-base "$T1" "${BASE[@]}"; b=1; alerta '(faltan al menos 1 copias|volvieron a verse 1 copias que estaban escondidas)' && b=0
  clona sano h3; rm -rf "$W/h3"; mv "$W/h2n" "$W/h3"; if [ "$t" = base ]; then corre h3 "$T1" "${BASE[@]}"; else corre h3 $((DOM - 5400 + D)) "${ARCH[@]}"; fi; c=1; alerta "no hay copias de $t entre el" && c=0
  if [ "$x" = "base 1" ]; then [ "$a$b$c$RC" = 0010 ]; si $? "esconde la ultima de la base: si la vuelve a poner, avisa; si no, LIMITE conocido (una suelta)"
  else [ "$a$b$c" = 000 ]; si $? "esconde las $k ultimas de $t: avisa el siguiente respaldo, ponga la ultima o ninguna"; fi; done
# Lo mismo en cada paso: esconde dos semanas de las que nombra la lista justo antes de ese paso y las deja asi, o las vuelve a poner despues.
awk -v a=$((DOM - 28 * D)) -v b=$((DOM - 15 * D + 60)) '$2 != "limpieza" && $3 > a && $3 < b {print $1}' "$W/meta.txt" > "$W/mes.txt"; mkdir "$W/mesq"; while read -r i; do cp "$W/sano/snapshots/$i" "$W/mesq/"; done < "$W/mes.txt"
paso_() { trampa "case \"\$*\" in '$1'*) for i in \$(cat '$W/mes.txt'); do rm -f \"\$RESTIC_REPOSITORY/snapshots/\$i\"; done; [ '$2' = no ] || { \"$HERR/restic\" \"\$@\"; r=\$?; cp -n '$W/mesq/'* \"\$RESTIC_REPOSITORY/snapshots/\"; exit \$r; } ;; esac"; }
for p in snapshots dump "forget --dry-run" "backup --host respaldo --tag limpieza" "forget --host respaldo --tag limpieza" prune check stats; do for v in no si; do
  clona sano i1; paso_ "$p" $v; corre "i1-${p%% *}-$v" "$DOM" "${LIMP[@]}"; sin_trampa; a=$RC; x="$(grep -aoE 'ALERTA: [^,.(]*' "$W/reg/$N.log" | head -n 1)"
  corre i1-b "$T1" "${BASE[@]}"; b=1; alerta 'faltan' && b=0
  if [ $v = no ]; then [ $a -ne 0 ] && [ -n "$x" ] && [ $b = 0 ]; si $? "esconde dos semanas justo antes de '${p%% -*}' y las deja: limpieza en rojo ($x) y el respaldo avisa"
  else case "$p" in snapshots|"forget --dry-run"|prune|stats) [ $a -ne 0 ] && [ -n "$x" ]; si $? "las esconde solo durante '$p': limpieza en rojo ($x)" ;;
    *) [ $a = 0 ] && [ $b = 1 ] && RESTIC_PASSWORD="$RESTIC_CLAVE" restic check >/dev/null 2>&1; si $? "las esconde solo durante '${p%% -*}': verde, y no se perdio nada" ;; esac; fi; done; done
grep -qF 'a alguna copia le falta un pedazo' "$G" && grep -qF 'la lista de copias cambio mientras corria la limpieza' "$G" && grep -qF 'copias que estaban escondidas' "$G"; si $? "la guia explica esas alertas"
# Que la propia limpieza le quite la unica que queda de un dia: 5 sueltas que nunca nombro nadie, a la vista solo mientras decide.
clona hace14 j1; L0=$((DOM - 14 * D)); mkdir "$W/j1q"; for k in $(seq 0 27); do copia base $((L0 + 3 * H + 360 + k * 6 * H)); [ $((k % 4)) -ne 3 ] || copia archivos $((L0 + D - 5400 + (k - 3) * 6 * H))
  [ $((k % 4)) -ne 1 ] || [ "$k" -gt 18 ] || ultimas base 1 | QUITADAS="$W/j1q" esconde; done
corre j1-l1 $L "${LIMP[@]}"; a=$RC; semana $L; n="$(hay limpieza)"
trampa "case \"\$1 \$2\" in 'forget --dry-run') cp -n '$W/j1q/'* \"\$RESTIC_REPOSITORY/snapshots/\" ;; esac"; corre j1-l2 "$DOM" "${LIMP[@]}"; sin_trampa; [ $a = 0 ] && alerta 'la lista de copias cambio mientras corria la limpieza' && [ "$(hay limpieza)" = "$n" ]; si $? "enseña copias sueltas solo mientras la limpieza decide cuales sobran: avisa y no quita nada"
echo "== la carrera dentro del respaldo, la casilla y el almacen joven"
# El respaldo ve la ultima, restic elige otra de hace un dia, y al final basura para que no se pueda mirar: rojo suelto.
clona sano k1; ultimas base 5 > "$W/k1.txt"; mkdir "$W/k1q"
trampa "[ \"\$1\" != backup ] || { while read -r i _; do mv \"\$RESTIC_REPOSITORY/snapshots/\$i\" '$W/k1q/'; done < '$W/k1.txt'; \"$HERR/restic\" \"\$@\"; r=\$?; cp -n '$W/k1q/'* \"\$RESTIC_REPOSITORY/snapshots/\"; head -c 300 /dev/urandom > \"\$RESTIC_REPOSITORY/snapshots/$(echo x | sha256sum | cut -c1-64)\"; exit \$r; }"
corre k1 "$DOM" "${BASE[@]}"; sin_trampa; sin_basura; [ $RC -ne 0 ] && ! dice ALERTA; a=$?; QUITADAS="$W/k1q" esconde < "$W/k1.txt"
corre k1-b "$T1" "${BASE[@]}"; alerta 'faltan al menos 1 copias'; b=$?; corre k1-b2 $((T1 + 6 * H)) "${BASE[@]}"; alerta 'faltan al menos 1 copias'; c=$?; corre k1-l $((T1 + 6 * H + 60)) "${LIMP[@]}"; [ "$a$b$c" = 000 ] && alerta 'faltan al menos 1 copias'; si $? "un rojo suelto para que restic se apoye en una vieja, y luego esconder las 5 de en medio: avisa cada trabajo, tambien la limpieza"
# La carrera: el guion ve la anterior, restic no ve ninguna, y todo vuelve antes de la revision final. La copia
# nueva no puede pasar por "la primera de todas": si no, bastaria esconder luego las listas y todo lo de antes.
todo_lo_de_antes() { awk '$2 == "base" || $2 == "limpieza"' "$W/meta.txt" | esconde; [ "$1" = base ] || awk '$2 == "archivos"' "$W/meta.txt" | esconde; }
carrera() { rm -rf "$W/kq"; mkdir "$W/kq"; ultimas "$1" 999 > "$W/k.txt"
  trampa "[ \"\$1\" != backup ] || { while read -r i _; do mv \"\$RESTIC_REPOSITORY/snapshots/\$i\" '$W/kq/'; done < '$W/k.txt'; \"$HERR/restic\" \"\$@\"; r=\$?; mv '$W/kq/'* \"\$RESTIC_REPOSITORY/snapshots/\"; exit \$r; }"; }
clona sano c1; carrera base; corre c1 "$DOM" "${BASE[@]}"; sin_trampa; x="$(rs snapshots --tag base --json | jq -r 'max_by(.time) | .parent // "-"')"; [ "$x" = "$(tail -n 1 "$W/k.txt" | cut -d' ' -f1)" ]; a=$?; todo_lo_de_antes todo
corre c1b "$T1" "${BASE[@]}"; alerta 'faltan al menos 1 copias'; b=$?; corre c1c $((T1 + 6 * H)) "${BASE[@]}"; alerta 'faltan al menos 1 copias'; c=$?; corre c1d $((T1 + 6 * H + 60)) env PRIMERA_LIMPIEZA=no "${LIMP[@]}"; alerta ''; [ "$a$b$c$?" = 0000 ]; si $? "esconde todas las copias justo mientras restic busca la anterior: la copia dice igual cual era, y si luego esconde listas y todo lo de antes, avisa cada trabajo"
clona sano c2; carrera archivos; corre c2 "$DOM" "${ARCH[@]}"; sin_trampa; a=$RC; todo_lo_de_antes todo; corre c2b "$T1" "${ARCH[@]}"; [ $a = 0 ] && alerta 'faltan al menos [12] copias'; si $? "lo mismo con los archivos"
# La misma carrera con dos procesos a la vez: el ladron espera el candado que deja "restic backup" y actua entonces.
cuantas() { find "$RESTIC_REPOSITORY/snapshots" -type f | wc -l; }
b=''; for i in 1 2 3; do clona sano c3; x="$(ultimas base 1 | cut -d' ' -f1)"; ultimas base 999 | cut -d' ' -f1 > "$W/k.txt"; rm -rf "$W/kq"; mkdir "$W/kq"; n="$(cuantas)"
  ( s=$SECONDS; while [ -z "$(ls -A "$RESTIC_REPOSITORY/locks")" ] && [ $((SECONDS - s)) -lt 60 ]; do :; done; (cd "$RESTIC_REPOSITORY/snapshots" && xargs mv -t "$W/kq" < "$W/k.txt")
    s=$SECONDS; while [ "$(cuantas)" -le $((n - $(wc -l < "$W/k.txt"))) ] && [ $((SECONDS - s)) -lt 60 ]; do :; done; mv "$W/kq/"* "$RESTIC_REPOSITORY/snapshots/" ) & l=$!
  corre c3 "$DOM" "${BASE[@]}"; wait $l; b="$b $( [ $RC = 0 ] && echo verde || echo rojo)"; y="$(rs snapshots --tag base --json | jq -r 'max_by(.time) | .parent // "-"')"; [ $RC -ne 0 ] || [ "$y" = "$x" ] || b="$b MAL"
  todo_lo_de_antes todo; corre c3b "$T1" "${BASE[@]}"; alerta '(faltan al menos 1 copias|no hay copias de base antes del)' || b="$b MAL"; done; ! grep -q MAL <<<"$b"; si $? "la misma carrera con dos procesos a la vez, tres veces ($b): al esconder luego lo de antes, avisa el siguiente respaldo"
clona sano c4; esconde < "$W/meta.txt"; corre c4 "$DOM" "${BASE[@]}"; alerta "no habia ninguna copia anterior de 'base'"; a=$?; corre c4b "$T1" "${BASE[@]}"; alerta 'no hay copias de base antes del'; b=$?; corre c4c $((T1 + 6 * H)) "${BASE[@]}"; [ "$a$b" = 00 ] && alerta 'no hay copias de base antes del'; si $? "lo esconde todo antes de un respaldo: avisa ese y todos los siguientes, no una sola vez"
# El estreno con un corte de internet no es una alerta (abajo, en la vida normal), pero solo si en el bucket no hay nada escondido:
# lo esconde todo, hace que la copia suba a ciegas, y el dueño marca "primera vez" ese dia y el siguiente.
clona sano c4e; esconde < "$W/meta.txt"; trampa "[ \"\$1\" != snapshots ] || [ -e '$W/c4e.ya' ] || { : > '$W/c4e.ya'; exit 1; }"; corre c4e "$DOM" env CREAR_ALMACEN=si "${BASE[@]}"; sin_trampa
alerta 'no hay copias de base antes del' && dice "la casilla 'primera vez' no cuenta" && ! dice 'es el estreno'; a=$?; corre c4e-b "$T1" env CREAR_ALMACEN=si "${BASE[@]}"
[ $a = 0 ] && alerta 'no hay copias de base antes del' && dice "la casilla 'primera vez' no cuenta: debajo"; si $? "lo esconde todo, la copia sube a ciegas y el dueño marca 'primera vez': no pasa por el estreno, avisa ese trabajo y el siguiente"
# La cuenta de la semana no puede callar porque pasen los dias: 7 escondidas a principio de semana y un domingo en rojo.
clona hace7 c5; for k in $(seq 0 27); do copia base $((L + 3 * H + 360 + k * 6 * H)); [ $((k % 4)) -ne 3 ] || copia archivos $((L + D - 5400 + (k / 4) * D)); case $k in 1|3|5|7|9|11|13) ultimas base 1 | esconde ;; esac; done; corre c5-l "$DOM" "${LIMP[@]}"; b=1; alerta 'en la ultima semana' && b=0
for k in $(seq 0 15); do t=$((T1 + k * 6 * H)); corre c5 $t "${BASE[@]}"; alerta 'en la (ultima semana|semana que termina el [0-9-]*) solo hay' || { b=1; echo "        callo a las $((k * 6)) h"; }; [ $((k % 4)) -ne 3 ] || copia archivos $((DOM - 5400 + (k / 4 + 1) * D)); done; si $b "7 sueltas: el aviso sigue en cada respaldo los 4 dias siguientes, aunque ya no caigan en los ultimos 7"
clona sano k2; esconde < "$W/mes.txt"; n="$(hay limpieza)"; corre k2 "$DOM" env PRIMERA_LIMPIEZA=si "${LIMP[@]}"; alerta 'faltan' && [ "$(hay limpieza)" = "$n" ]; si $? "si FALTAN copias, ni con la casilla escribe una lista que lo de por bueno"; dice 'la casilla no sirve .faltan al menos'; si $? "y dice que para eso la casilla no sirve"
clona sano k3; ultimas base 12 | esconde; corre k3 "$DOM" env PRIMERA_LIMPIEZA=si "${LIMP[@]}"; alerta ".*la copia mas nueva de 'base'" && dice 'la casilla no sirve'; a=$?; corre k3-b "$T1" "${BASE[@]}"; corre k3-c $((T1 + 6 * H)) "${BASE[@]}"; [ $a = 0 ] && alerta 'en la ultima semana'; si $? "esconde las 12 ultimas justo cuando el dueño marca la casilla: no la acepta, y los respaldos siguen avisando"
clona sano k4; awk '$2 != "limpieza"' "$W/meta.txt" | head -n 20 | esconde; b=0; corre k4 "$DOM" "${BASE[@]}"; alerta 'faltan al menos 20' || b=1; corre k4 "$DOM" "${ARCH[@]}"; alerta 'faltan al menos 20' || b=1; corre k4 "$DOM" "${LIMP[@]}"; alerta 'faltan al menos 20' || b=1; si $b "esconde las 20 mas viejas: avisan los tres"
export RESTIC_REPOSITORY="$W/joven"; nuevo; corre j-0 $((DOM - 5 * D)) env CREAR_ALMACEN=si "${BASE[@]}"; corre j-a $((DOM - 5 * D + 60)) env PRIMERA_VEZ=si "${ARCH[@]}"; corre j-l $((DOM - 5 * D + 120)) env PRIMERA_LIMPIEZA=si "${LIMP[@]}"; a=$RC
for k in $(seq 1 19); do copia base $((DOM - 5 * D + k * 6 * H)); [ $((k % 4)) -ne 0 ] || copia archivos $((DOM - 5 * D + 60 + k * 6 * H)); done; meta > "$W/joven.txt"
b=''; for x in 'NR <= 8' 'NR > 8 && NR < 15 && $2 == "base"' '$2 == "base"' "\$3 > $((DOM - 2 * D))" 'NR % 2 && $2 == "base"'; do clona joven j2; awk "\$2 == \"limpieza\" || ($x)" "$W/joven.txt" | esconde; corre j2 "$DOM" "${BASE[@]}"; alerta '' || b="$b [$x]"; done
[ "$a$b" = 0 ]; si $? "almacen de 5 dias, sin las listas y sin las primeras, las de en medio, todas las de la base, las ultimas o la mitad: siempre avisa el siguiente respaldo$b"
clona joven j3; awk '$2 == "limpieza"' "$W/joven.txt" | esconde; corre j3 "$DOM" "${BASE[@]}"; a=$RC; corre j3-l "$DOM" "${LIMP[@]}"; [ $a = 0 ] && alerta 'no esta la lista'; si $? "si solo esconde las listas: LIMITE conocido, avisa la limpieza (no falta ninguna copia)"
clona joven j4; awk '$2 == "limpieza" || $2 == "archivos"' "$W/joven.txt" | esconde; corre j4 "$DOM" "${BASE[@]}"; a=$RC; corre j4-a $((DOM + 60)) "${ARCH[@]}"; alerta "no habia ninguna copia anterior de 'archivos'"; b=$?; corre j4-b "$T1" "${BASE[@]}"; [ "$a$b" = 00 ] && alerta 'no hay copias de archivos antes del'; si $? "y si esconde ademas todas las de los archivos: LIMITE conocido, avisa el de los archivos (un dia), y desde ahi todos"
# Estrenar sin la casilla del 2: rojo, y con la casilla se arregla (PASOS-EDGAR.md, parte 8).
export RESTIC_REPOSITORY="$W/olvido"; nuevo; corre o1 $((DOM - 3000)) env CREAR_ALMACEN=si "${BASE[@]}"; a=$RC; corre o2 $((DOM - 2900)) "${ARCH[@]}"; alerta 'no habia ninguna'; b=$?; corre o3 $((DOM - 2800)) env PRIMERA_VEZ=si "${ARCH[@]}"; c=$RC; corre o4 $((DOM - 2700)) "${BASE[@]}"; d=$RC; corre o5 $((DOM - 2600)) env PRIMERA_LIMPIEZA=si "${LIMP[@]}"; e=$RC; corre o6 "$DOM" "${ARCH[@]}"; [ "$a$b$c$d$e$RC" = 000000 ]; si $? "estreno sin la casilla de los archivos: rojo; otra vez con ella, y todo en verde"
# Sueltas a caballo de un domingo: la cuenta es de limpieza a limpieza.
clona hace7 s2; rojos=0; nb=0; na=0; for k in $(seq 0 55); do t=$((L + 3 * H + 360 + k * 6 * H)); if [ "$k" = 28 ]; then corre s2-l "$DOM" "${LIMP[@]}"; [ $RC = 0 ] || rojos=$((rojos + 1)); fi
  corre s2-b $t "${BASE[@]}"; [ $RC = 0 ] || rojos=$((rojos + 1)); case $k in 16|18|20|22|24|26|29|31|33|35|37|39) ultimas base 1 | esconde; nb=$((nb + 1)) ;; esac
  if [ $((k % 4)) = 3 ]; then corre s2-a $((L + D - 5400 + (k / 4) * D)) "${ARCH[@]}"; [ $RC = 0 ] || rojos=$((rojos + 1)); case $((k / 4)) in 3|5|7|9) ultimas archivos 1 | esconde; na=$((na + 1)) ;; esac; fi; done
corre s2-l2 $((DOM + 7 * D)) "${LIMP[@]}"; [ $rojos = 0 ] && [ $RC = 0 ] && [ "$nb $na" = "12 4" ] && grep -q 'hasta 12 de la base y 4 de los' "$AQUI/../LEEME.md"; si $? "LIMITE conocido: a caballo de un domingo, 12 de la base y 4 de los archivos en una semana (rojos: $rojos)"

guia() { grep -F -- "$1" "$G" | grep -q 'parte E'; }
echo "== las casillas (ronda E): solo aceptan lo que deja un percance de verdad, nunca una historia mas corta"
rojo_suelto() { local n="$1" t="$2"; shift 2; basura; corre "$n" "$t" "$@"; sin_basura; debajo "basura-$n" "$t"; }   # basura un momento: rojo sin ALERTA, y la copia sube a ciegas, sin anterior; la basura queda debajo
casilla() { corre "$1" "$2" env PRIMERA_LIMPIEZA=si "${LIMP[@]}"; }
no_acepta() { alerta "$1" && dice 'la casilla no sirve' && [ "$(hay limpieza)" = "$2" ]; }   # avisa, lo dice y NO escribe lista
dos_rojos() { rojo_suelto "$1-b" $((DOM - 600)) "${BASE[@]}"; a=$RC; dice ALERTA && a=9; rojo_suelto "$1-a" $((DOM - 500)) "${ARCH[@]}"; dice ALERTA && a=9; [ "$a$RC" = 11 ]; }
fecha() { date -u -d "@$1" +%FT%H:%M; }
# El ataque medido: un rojo suelto en el 1 y otro en el 2, y justo antes de que el dueño marque la casilla del 3,
# esconder TODAS las listas y TODO lo de antes de esas dos copias.
clona sano e1; dos_rojos e1; a=$?; esconde < "$W/meta.txt"; v="$(meta | wc -l)"
casilla e1-l "$DOM"; [ $a = 0 ] && [ "$v" = 2 ] && no_acepta 'no esta la lista.*no hay copias de base antes del.*no hay copias de archivos antes del' 0 && dice 'no es la primera limpieza'; si $? "dos rojos sueltos y, justo antes de la casilla, esconder todas las listas y todo lo de antes: la casilla NO lo acepta"
corre e1-b2 "$T1" "${BASE[@]}"; alerta 'no hay copias de base antes del'; a=$?; semana "$DOM"; casilla e1-l2 $((DOM + 7 * D)); [ $a = 0 ] && no_acepta '.*no hay copias de base antes del' 0; si $? "y los respaldos siguen avisando; a la semana, con la casilla otra vez, tampoco"
clona e1 e1s; rm -rf "$RESTIC_REPOSITORY.escondido"; casilla e1s "$DOM"; no_acepta '.*no hay copias de base antes del' 0 && dice 'la casilla no sirve \(no hay copias de base antes del'; si $? "aunque no se pudiera saber que hay copias escondidas, 'no hay copias antes del' no lo acepta ninguna casilla"
# Variante (a): lo esconde durante un hueco de verdad (dos dias sin GitHub).
clona sano e2; dos_rojos e2; esconde < "$W/meta.txt"; Z=$((DOM + 2 * D + 6 * H))
corre e2-b2 "$Z" "${BASE[@]}"; alerta 'no hay copias de base antes del.*no hay copias de base entre el' && ! dice 'casilla|es solo eso'; a=$?; corre e2-a2 $((Z + 60)) "${ARCH[@]}"; alerta '.*antes del'; b=$?
casilla e2-l $((Z + 120)); [ "$a$b" = 00 ] && no_acepta '.*antes del' 0; si $? "lo mismo durante un hueco de verdad: los avisos no invitan a marcar nada, y la casilla no lo acepta"
# Variante (b): sin hueco de verdad; lo fabrica con basura en los indices dos dias.
clona sano e3; dos_rojos e3; x="$RESTIC_REPOSITORY/index/$(echo y | sha256sum | cut -c1-64)"; head -c 300 /dev/urandom > "$x"
corre e3-r1 $((DOM + 6 * H)) "${BASE[@]}"; a=$RC; dice ALERTA && a=9; corre e3-r2 $((DOM + D)) "${ARCH[@]}"; b=$RC; dice ALERTA && b=9; rm -f "$x"; esconde < "$W/meta.txt"
corre e3-b2 "$Z" "${BASE[@]}"; alerta '.*antes del'; c=$?; corre e3-a2 $((Z + 60)) "${ARCH[@]}"; casilla e3-l $((Z + 120)); [ "$a$b$c" = 110 ] && no_acepta '.*antes del' 0; si $? "un hueco fabricado con basura en los indices (rojos sin ALERTA) y esconder todo lo de antes: tampoco"
# Variante (c): deja las listas; esconde solo entre la ultima copia de la lista y la que subio a ciegas.
clona sano e4; dos_rojos e4; meta | awk -v l=$L -v m=$((DOM - 700)) '$2 != "limpieza" && $3 > l && $3 < m' | esconde; n="$(hay limpieza)"
casilla e4-l "$DOM"; no_acepta 'no hay copias de (base|archivos) entre el' "$n"; a=$?; corre e4-b2 "$T1" "${BASE[@]}"; [ $a = 0 ] && alerta '.*entre el'; si $? "dejando las listas y escondiendo la semana hasta la copia sin anterior: un hueco sin su aviso no lo acepta la casilla"
# Lo que SI acepta, como dice la guia: dos dias sin GitHub, sin ladron.
clona sano e5; Z=$((DOM + 2 * D + 3 * H + 360)); n="$(hay limpieza)"; debajo quitada-por-la-limpieza $((L - 8 * D))   # como en el bucket: lo que la limpieza quito sigue debajo, y es de antes de su lista
corre e5-b "$Z" "${BASE[@]}"; alerta "no hay copias de base entre el $(fecha $((DOM - 3 * H + 360))) y el $(fecha "$Z") UTC \(54 horas; toca una cada 6\)$" && ! dice 'casilla|es solo eso'; a=$?
corre e5-a $((DOM + 2 * D + 7 * H)) "${ARCH[@]}"; alerta '.*no hay copias de archivos entre el' && ! dice 'casilla|es solo eso'; b=$?
corre e5-b2 $((Z + 6 * H)) "${BASE[@]}"; alerta "en la ultima semana solo hay 20 copias de 'base' y tocaban 28 \(hueco ya avisado: base entre el $(fecha $((DOM - 3 * H + 360))) y el $(fecha "$Z") UTC \(54 horas\)\)"; c=$?
[ "$a$b$c" = 000 ]; si $? "dos dias sin GitHub: el 1 y el 2 avisan con las dos fechas del hueco (para compararlas con Actions), y luego de la cuenta de la semana"
cp -r "$W/e5" "$W/e5pre"; corre e5-l0 $((Z + 6 * H + 60)) "${LIMP[@]}"; alerta 'en la ultima semana solo hay 20' && [ "$(hay limpieza)" = "$n" ] && ! dice 'casilla'; si $? "la limpieza, sin casilla, avisa y no escribe lista"
casilla e5-l $((Z + 6 * H + 120)); a=$RC; dice "Con la casilla se acepto SOLO esto: un hueco sin copias de base entre el $(fecha $((DOM - 3 * H + 360))) y el $(fecha "$Z") UTC \(54 horas\) \(se miro que en el bucket no hay nada escondido ni tapado de despues del $(fecha $((L - 3 * H + 360))) UTC\)\.$" && dice "La copia mas vieja que se ve: base [0-9-]{10} \([0-9a-f]{8}\), archivos [0-9-]{10} \([0-9a-f]{8}\)\. Comparala con la de tu papel"; b=$?
corre e5-b3 $((Z + 12 * H)) "${BASE[@]}"; c=$RC; corre e5-a3 $((DOM + 3 * D + 7 * H)) "${ARCH[@]}"; [ "$a$b$c$RC" = 0000 ]; si $? "con la casilla: acepta ese hueco, dice cual fue y cual es la copia mas vieja que se ve, y todo vuelve a verde"
corre e5-ver $((Z + 12 * H)) "$S/ver-copias.sh"; [ "$(grep -o 'base [0-9-]* ([0-9a-f]*), archivos [0-9-]* ([0-9a-f]*)' "$W/reg/e5-ver.log")" = "$(grep -o 'base [0-9-]* ([0-9a-f]*), archivos [0-9-]* ([0-9a-f]*)' "$W/reg/e5-l.log")" ]; si $? "la mas vieja que dice la limpieza es la misma que enseña 'Ver las copias' (la del papel)"
# Mientras corre la limpieza con la casilla: esconde dos semanas de las que nombra la lista justo antes de escribirla.
clona e5pre e10; paso_ "backup --host respaldo --tag limpieza" no; casilla e10 $((Z + 6 * H + 120)); sin_trampa; alerta '(a alguna copia le falta un pedazo|faltan al menos)' && dice 'se acepto SOLO esto'; a=$?; corre e10-b $((Z + 12 * H)) "${BASE[@]}"; [ $a = 0 ] && alerta 'faltan al menos'; si $? "si esconde copias mientras la limpieza corre con la casilla: sale en rojo y el respaldo avisa"
# El mismo hueco de verdad, y el ladron esconde ademas las 4 copias de antes: el hueco que se avisa empieza un dia
# antes. Esas copias siguen debajo con su hora, y por eso la casilla no lo acepta.
clona sano e6; ultimas base 4 | esconde; n="$(hay limpieza)"; corre e6-b "$Z" "${BASE[@]}"; alerta "no hay copias de base entre el $(fecha $((DOM - 27 * H + 360))) y el $(fecha "$Z") UTC \(78 horas"; a=$?
corre e6-a $((DOM + 2 * D + 7 * H)) "${ARCH[@]}"; corre e6-b2 $((Z + 6 * H)) "${BASE[@]}"; alerta ".*solo hay 16 copias de 'base' y tocaban 28 \(hueco ya avisado"; b=$?
casilla e6-l $((Z + 6 * H + 120)); no_acepta '.*hueco ya avisado' "$n" && dice 'la casilla no sirve \(debajo, en el bucket, hay 4 copias o listas escondidas o tapadas, subidas despues del' && guia 'debajo, en el bucket, hay N'; c=$?
corre e6-b3 $((Z + 12 * H)) "${BASE[@]}"; [ "$a$b$c" = 000 ] && alerta '.*hueco ya avisado' && grep -q 'corridas en verde dentro' "$G"; si $? "un hueco ya avisado, mas ancho que el de verdad (4 copias de antes escondidas): la casilla NO lo acepta, porque esas copias siguen debajo con su hora, y los respaldos siguen avisando"
# Y si el ladron solo metio basura un momento (un rojo suelto) y luego GitHub falta dos dias de verdad: la basura
# queda debajo, y la casilla tampoco quita ese hueco. Lo acepta a mano quien ayuda, despues de mirar.
clona sano e6d; rojo_suelto e6d-r $((DOM - 600)) "${BASE[@]}"; n="$(hay limpieza)"; corre e6d-b "$Z" "${BASE[@]}"; corre e6d-a $((DOM + 2 * D + 7 * H)) "${ARCH[@]}"; corre e6d-b2 $((Z + 6 * H)) "${BASE[@]}"
casilla e6d-l $((Z + 6 * H + 120)); no_acepta '.*hueco ya avisado' "$n" && dice 'debajo, en el bucket, hay 1 copias o listas escondidas o tapadas'; a=$?
corre e6d-m $((Z + 6 * H + 180)) env PRIMERA_LIMPIEZA=si ACEPTAR_FALTAN=si "${LIMP[@]}"; [ "$a$RC" = 00 ] && dice 'ACEPTADO A MANO' && dice 'La copia mas vieja que se ve'; si $? "un rojo suelto con basura y luego dos dias sin GitHub de verdad: la casilla no quita el hueco (la basura quedo debajo); a mano, quien ayuda, si"
clona sano e6b; ultimas base 4 | esconde; awk -v l=$L '$2 == "base" && $3 <= l' "$W/meta.txt" | tail -n 1 | esconde; n="$(hay limpieza)"; corre e6b-b "$Z" "${BASE[@]}"; corre e6b-a $((DOM + 2 * D + 7 * H)) "${ARCH[@]}"
casilla e6b-l $((Z + 6 * H + 120)); no_acepta 'faltan al menos 1 copias' "$n"; si $? "y no pasa de lo hecho desde la ultima limpieza: con una sola copia de la lista escondida, la casilla no acepta nada"
# Justo antes de la casilla, cada movimiento por separado (el almacen venia sano y no habia nada que aceptar).
b=''; for x in 'listas:$2 == "limpieza"' 'la ultima lista:$2 == "limpieza" && $3 > '"$((L - 60))" 'las mas viejas:NR <= 6' 'un bloque de en medio de la semana:$2 == "base" && $3 > '"$((L + D))"' && $3 < '"$((L + 4 * D))" 'una si y una no:$2 == "base" && $3 > '"$L"' && NR % 2' 'todos los archivos de la semana:$2 == "archivos" && $3 > '"$L"; do
  clona sano e7; awk "${x#*:}" "$W/meta.txt" | esconde; n="$(hay limpieza)"; casilla e7 "$DOM"; if no_acepta '' "$n"; then echo "        ${x%%:*}: $(grep -aoE 'ALERTA: [^.(;]*' "$W/reg/e7.log" | head -n 1)"; else b="$b [${x%%:*}]"; fi; done
[ -z "$b" ]; si $? "justo antes de la casilla esconde las listas, la ultima lista, las mas viejas, un bloque, una si y una no o los archivos: nunca lo acepta$b"
# Volver a poner copias que la limpieza ya habia quitado.
clona sano e7v; n="$(meta | wc -l)"; repone "$W/hace14/snapshots"; m="$(meta | wc -l)"; corre e7v-b $((DOM - 600)) "${BASE[@]}"; a=$RC; corre e7v-l "$DOM" "${LIMP[@]}"
[ "$a$RC" = 00 ] && [ "$m" -gt "$n" ] && [ "$(meta | awk '$2 != "limpieza"' | wc -l)" -le "$n" ]; si $? "LIMITE conocido: vuelve a poner $((m - n)) copias viejas que la limpieza ya habia quitado: nadie avisa, no se pierde nada y la limpieza las quita otra vez"
# Las casillas de "primera vez", marcadas otro dia.
clona sano e8; esconde < "$W/meta.txt"
corre e8-b "$DOM" env CREAR_ALMACEN=si "${BASE[@]}"; alerta "no habia ninguna copia anterior de 'base'" && dice "la casilla 'primera vez' no cuenta: debajo, en el bucket, hay [0-9]* copias"; a=$?
corre e8-a $((DOM + 60)) env PRIMERA_VEZ=si "${ARCH[@]}"; alerta "no habia ninguna copia anterior de 'archivos'" && dice "la casilla 'primera vez' no cuenta"; b=$?
casilla e8-l $((DOM + 120)); no_acepta 'no esta la lista' 0 && dice 'no es la primera limpieza'; c=$?; corre e8-b2 "$T1" "${BASE[@]}"; [ "$a$b$c" = 000 ] && alerta 'no hay copias de base antes del'; si $? "lo esconde TODO y el dueño marca las tres casillas de 'primera vez': ninguna cuenta, los tres avisan y siguen avisando"
clona sano e8c; mkdir -p "$RESTIC_REPOSITORY.escondido"; mv "$RESTIC_REPOSITORY/config" "$RESTIC_REPOSITORY.escondido/config"
corre e8c "$DOM" env CREAR_ALMACEN=si "${BASE[@]}"; [ $RC -ne 0 ] && dice 'debajo hay uno escondido.*parte E' && [ ! -e "$RESTIC_REPOSITORY/config" ] && guia 'debajo hay uno escondido'; si $? "esconde el config y el dueño marca 'primera vez': NO se crea un almacen nuevo encima"
clona sano e8d; corre e8d-b $((DOM - 600)) env CREAR_ALMACEN=si "${BASE[@]}"; a=$RC; corre e8d-a $((DOM - 500)) env PRIMERA_VEZ=si "${ARCH[@]}"; b=$RC; casilla e8d-l "$DOM"; c=$RC; dice 'no hizo falta' || c=9; meta > "$W/e8d.txt"
rojo_suelto e8d-r "$T1" "${BASE[@]}"; esconde < "$W/e8d.txt"; corre e8d-b2 $((T1 + 6 * H)) "${BASE[@]}"; [ "$a$b$c" = 000 ] && alerta 'no hay copias de base antes del'; si $? "sin ladron, las tres casillas marcadas por error otro dia: verde y no cambian nada; un rojo suelto y esconder todo lo de antes se sigue notando"
# El almacen joven (5 dias, una sola lista).
clona joven e9; dos_rojos e9; a=$?; esconde < "$W/joven.txt"; casilla e9-l "$DOM"; [ $a = 0 ] && no_acepta '.*antes del' 0; b=$?; corre e9-b "$T1" env CREAR_ALMACEN=si "${BASE[@]}"; [ $b = 0 ] && alerta '.*antes del' && dice 'no cuenta'; si $? "almacen joven: dos rojos sueltos, esconder todo lo de antes y marcar las casillas: no lo aceptan"
clona joven e9b; awk '$2 == "limpieza"' "$W/joven.txt" | esconde; casilla e9b-l "$DOM"; no_acepta 'no esta la lista' 0 && dice 'no es la primera limpieza'; si $? "almacen joven: esconde solo la lista y el dueño marca 'primera limpieza': no la acepta (no es la primera)"
grep -q "se acepto SOLO esto: que esta es la primera copia de 'base'" "$W/reg/j-0.log" && grep -q "se acepto SOLO esto: que esta es la primera copia de 'archivos'" "$W/reg/j-a.log" && grep -q 'se acepto SOLO esto: que esta es la primera limpieza' "$W/reg/j-l.log" && grep -q 'La copia mas vieja que se ve: base' "$W/reg/j-l.log"; si $? "y en el estreno de verdad cada casilla dice que acepto"
grep -q "se acepto SOLO esto: que la primera copia de 'archivos' es la del" "$W/reg/o3.log"; si $? "estreno sin la casilla del 2 y repetido con ella: la casilla firma cual es la primera"

echo "== que cada aviso lleve a la parte E, y que la copia de hoy se guarde si se puede"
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
for i in 0 7 14 21; do clona b9 b9x; copia base $((DOM + i * D - 60)); copia archivos $((DOM + i * D - 50)); corre "b9-$i" $((DOM + i * D)) env PRIMERA_LIMPIEZA=si ACEPTAR_FALTAN=si "${LIMP[@]}"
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
  echo '{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Action":["s3:ListBucket","s3:ListBucketVersions","s3:GetBucketLocation","s3:GetObject","s3:GetObjectVersion","s3:PutObject","s3:DeleteObject"],"Resource":["arn:aws:s3:::*"]}]}' > "$W/b2.json"
  mc admin policy create m b2 "$W/b2.json"; mc admin policy attach m b2 --user llaveb2; mc mirror --quiet "$W/sano" m/copias && mc mb --with-lock m/dos && mc mirror --quiet "$W/sano" m/dos; } >"$W/mc.log" 2>&1; si $? "montaje"
export B2_PUNTO="http://127.0.0.1:$PM" B2_REGION=us-east-1 B2_BUCKET=copias B2_LLAVE_ID=llaveb2 B2_LLAVE_SECRETA=llaveb2secreta; export RESTIC_REPOSITORY="s3:$B2_PUNTO/copias"
real() { local n="$1"; shift; env RUNNER_TEMP="$W/tmp" "$@" >"$W/reg/$n.log" 2>&1; RC=$?; N="$n"; }
MC_CONFIG_DIR="$W/mcl" mc alias set l "http://127.0.0.1:$PM" llaveb2 llaveb2secreta >/dev/null 2>&1
ladron() { MC_CONFIG_DIR="$W/mcl" mc "$@"; }
bucket_nuevo() { env MC_CONFIG_DIR="$W/mc" mc mb --with-lock "m/$1" >/dev/null 2>&1; printf prueba | ladron pipe --quiet "l/$1/prueba-de-borrado.txt" >/dev/null 2>&1; ladron rm --quiet "l/$1/prueba-de-borrado.txt" >/dev/null 2>&1; }   # como lo deja crear-bucket-b2.sh
real r-base "${BASE[@]}"; a=$RC; real r-arch "${ARCH[@]}"; b=$RC; real r-limp "${LIMP[@]}"; [ "$a$b$RC" = 000 ]; si $? "un domingo normal"
BUENA="$(sed -n 's/.*hora buena para un rescate: //p' "$W/reg/r-limp.log")"; sleep 2
corre r-ver0 "$(date +%s)" "$S/ver-copias.sh"; v0="$(grep 'La mas vieja' "$W/reg/r-ver0.log")"; quedan="$(grep -c ' UTC$' "$W/reg/r-ver0.log")"
# Una suelta que no noto nadie (RESTAURAR.md, "Una copia que nadie echo de menos").
real r-suelta "${BASE[@]}"; SUELTA="$(sed -n 's/.*guardada y cifrada: //p' "$W/reg/r-suelta.log")"
MC_CONFIG_DIR="$W/mcl" mc rm --quiet "l/copias/snapshots/$(AWS_ACCESS_KEY_ID=$B2_LLAVE_ID AWS_SECRET_ACCESS_KEY=$B2_LLAVE_SECRETA rs snapshots --json | jq -r --arg s "$SUELTA" '.[] | select(.id | startswith($s)) | .id')" >/dev/null 2>&1
real r-suelta2 env CREAR_ALMACEN=si "${BASE[@]}"; a=$RC; dice "la casilla 'primera vez' no cuenta: debajo, en el bucket, hay [0-9]* copias o listas escondidas"; si $? "en un almacen que ya paso una limpieza, la casilla 'primera vez' marcada por error no cuenta (lo dicen las versiones del bucket)"; real r-suelta3 "$S/rescatar-escondidos.sh" "$SUELTA" "$W/r-suelta"; [ "$a$RC" = 00 ] && dice "la copia $SUELTA viene entera" && RESTIC_REPOSITORY="$W/r-suelta" rs restore "$SUELTA" --target "$W/r-suelta-fuera" >/dev/null 2>&1 && [ -s "$(find "$W/r-suelta-fuera" -name cambia.bin)" ]; si $? "una suelta escondida sin ningun aviso: se saca con su numero, aunque la escondiera enseguida"
real r-nohay "$S/rescatar-escondidos.sh" 0123abcd "$W/r-nohay"; [ $RC -ne 0 ] && dice 'en el bucket no esta la copia 0123abcd' && ! dice inesperada; si $? "un numero que no existe: lo dice"
r3() { AWS_ACCESS_KEY_ID=$B2_LLAVE_ID AWS_SECRET_ACCESS_KEY=$B2_LLAVE_SECRETA rs "$@"; }
r3 snapshots --json | jq -r 'sort_by(.time)[] | "\(.id) \(.tags[0])"' | awk '$2 != "limpieza" && !visto[$2]++ {next} {print "l/copias/snapshots/" $1}' > "$W/tapar.txt"
MC_CONFIG_DIR="$W/mcl" xargs -n 50 mc rm --quiet < "$W/tapar.txt" >/dev/null 2>&1
[ "$(r3 snapshots --json | jq length)" = 2 ]; si $? "el ladron esconde todo menos la primera de cada tipo, y las listas"
real r-rojo "${BASE[@]}"; alerta 'no esta la lista.*no hay copias de base entre el'; si $? "el siguiente respaldo avisa"; real r-rojo2 "${BASE[@]}"; alerta 'no esta la lista'; si $? "y el de despues tambien"
real r-rojo3 env PRIMERA_VEZ=si "${ARCH[@]}"; a=1; alerta '' && dice 'no cuenta' && a=0; real r-casilla env PRIMERA_LIMPIEZA=si "${LIMP[@]}"; [ $a = 0 ] && alerta 'no esta la lista' && dice 'la casilla no sirve' && dice 'no es la primera limpieza'; si $? "y si el dueño marca entonces las casillas, no lo aceptan"
sleep 2; MALA="$(date -u +%FT%TZ)"; sleep 1
real r-mala "$S/rescatar-escondidos.sh" "$MALA" "$W/r-mala"; [ $RC -eq 0 ] && dice 'copias o listas no estaban a la vista a esa hora: se sacaron de debajo' && dice 'no falta ninguna de ella' && dice 'entero y completo'; si $? "rescate con una hora de despues del sabotaje: saca de debajo lo escondido y sale completo"
[ "$(($(sed -n 's/^trae \([0-9]*\) copias.*/\1/p' "$W/reg/r-mala.log" | paste -sd+)))" = $((quedan - $(RESTIC_REPOSITORY="$W/r-mala" hay limpieza) + 5)) ]; si $? "y trae todas: las de la lista, las dos de antes de esconderlas y las tres de despues"
clona r-mala r9; Z=$(($(date +%s) + 6 * H)); corre k1 $Z "${BASE[@]}"; a=$RC; corre k2 $((Z + 60)) "${ARCH[@]}"; b=$RC; corre k3 $((Z + 120)) "${LIMP[@]}"; [ "$a$b$RC" = 000 ]; si $? "y sobre lo rescatado los trabajos siguen en verde"
real r-buena "$S/rescatar-escondidos.sh" "$BUENA" "$W/r-buena"; [ $RC -eq 0 ] && dice 'entero y completo' && dice 'UTC, 0 h antes de la hora del rescate'; si $? "rescate con la hora que dejo escrita la ultima limpieza buena: completo"
sed -n 's/^\(trae .*\)/        \1/p' "$W/reg/r-buena.log"
[ "$(($(sed -n 's/^trae \([0-9]*\) copias.*/\1/p' "$W/reg/r-buena.log" | paste -sd+)))" = $((quedan - $(RESTIC_REPOSITORY="$W/r-buena" hay limpieza))) ]; si $? "y dice cuantas trae: las mismas que habia"
real r-otra "$S/rescatar-escondidos.sh" "$BUENA" "$W/r-buena"; [ $RC -ne 0 ] && dice 'ya existe la carpeta'; si $? "no mezcla dos rescates en la misma carpeta"
real r-hora "$S/rescatar-escondidos.sh" "ayer por la tarde" "$W/r-x"; [ $RC -ne 0 ] && dice 'no entiendo la hora'; si $? "una hora mal escrita: lo dice"
# Otras formas de quedar incompleto, con la lista a la vista.
env MC_CONFIG_DIR="$W/mc" mc mb --with-lock m/copias2 >/dev/null 2>&1; clona sano r4; awk -v l=$((DOM - 3 * D)) '$3 > l' "$W/meta.txt" | esconde; mc mirror --quiet "$W/r4" m/copias2 >/dev/null 2>&1
raiz() { real "$1" env B2_BUCKET="$2" B2_LLAVE_ID=raiz B2_LLAVE_SECRETA=raizraiz "$S/rescatar-escondidos.sh" "$(date -u +%FT%TZ)" "$W/$1"; }
sleep 1; raiz r-nuevas copias2; [ $RC -ne 0 ] && dice 'INCOMPLETO: en la ultima semana solo hay'; si $? "faltan las de los ultimos 3 dias: INCOMPLETO"
mc mb m/copias3 >/dev/null 2>&1; clona sano r5; awk '$2 == "base"' "$W/meta.txt" | sed -n 10p | esconde; mc mirror --quiet "$W/r5" m/copias3 >/dev/null 2>&1
sleep 1; raiz r-una copias3; [ $RC -ne 0 ] && dice 'INCOMPLETO: faltan al menos 1 copias'; si $? "falta una sola de la lista: INCOMPLETO"
mc mb m/copias4 >/dev/null 2>&1; clona sano r6; find "$RESTIC_REPOSITORY/data" -type f -size +200k | head -n 1 | while read -r p; do tapar "$p"; done; mc mirror --quiet "$W/r6" m/copias4 >/dev/null 2>&1
sleep 1; raiz r-tapado copias4; [ $RC -ne 0 ] && dice '(lo rescatado no esta entero|no se pudo leer la lista de copias de la ultima limpieza)' && ! dice 'entero y completo'; si $? "un bulto tapado con basura del mismo tamaño: el rescate lee todo y lo nota"
mc mb m/copias5 >/dev/null 2>&1; mc mirror --quiet "$W/sano" m/copias5 >/dev/null 2>&1
sleep 1; raiz r-sabado copias5; [ $RC -eq 0 ] && dice 'entero y completo'; si $? "con la hora de justo antes de una limpieza (el sabado que dice la guia): completo"
# Como sigue la guía: 1 y 2 en rojo por los días que faltan, hasta que el 3 corre con su casilla.
clona r-buena r7; Z=$(($(date +%s) + 3 * D)); corre g1 $Z "${BASE[@]}"; a=1; alerta 'no hay copias de base entre el' && a=0; corre g1b $((Z + 60)) "${BASE[@]}"; [ $a = 0 ] && alerta 'en la ultima semana solo hay'; si $? "tras el rescate: el 1 avisa de los dias que faltan, tambien la segunda vez"
corre g2 $((Z + 120)) "${ARCH[@]}"; alerta ''; si $? "y el 2"
corre g3 $((Z + 240)) env PRIMERA_LIMPIEZA=si "${LIMP[@]}"; a=$RC; corre g3b $((Z + 300)) "${LIMP[@]}"; b=$RC; corre g3c $((Z + 6 * H)) "${BASE[@]}"; [ "$a$b$RC" = 000 ]; si $? "el 3 con su casilla, y desde ahi todo en verde"
clona r-buena r8; Z=$(($(date +%s) + 40 * D)); corre h1 $Z "${BASE[@]}"; corre h1b $((Z + 60)) "${BASE[@]}"; alerta '.*la lista de la ultima limpieza es vieja'; a=$?; corre h2 $((Z + 120)) "${ARCH[@]}"; corre h3 $((Z + 240)) env PRIMERA_LIMPIEZA=si "${LIMP[@]}"; b=$RC; corre h4 $((Z + 6 * H)) "${BASE[@]}"
[ "$a$b$RC" = 000 ]; si $? "si se descubrio tarde (40 dias): el 1 y el 2 avisan de la lista vieja hasta que el 3 corre con su casilla"

# Las casillas de "primera vez" contra un bucket de verdad, con versiones y con la llave que no puede borrar.
bucket_nuevo estreno; E=(env B2_BUCKET=estreno RESTIC_REPOSITORY="s3:$B2_PUNTO/estreno")
real n-0 "${E[@]}" "${BASE[@]}"; [ $RC -ne 0 ] && dice 'no hay almacen de copias' && ! dice 'marcando'; a=$?
real n-1 "${E[@]}" CREAR_ALMACEN=si "${BASE[@]}"; b=$RC; dice 'antes se miro que en el bucket no hubiera otro escondido' || b=9; real n-2 "${E[@]}" PRIMERA_VEZ=si "${ARCH[@]}"; c=$RC; real n-3 "${E[@]}" PRIMERA_LIMPIEZA=si "${LIMP[@]}"
[ "$a$b$c$RC" = 0000 ] && dice 'se acepto SOLO esto: que esta es la primera limpieza'; si $? "bucket nuevo: sin casilla no crea nada; con las tres casillas de PASOS-EDGAR.md, parte 8, estrena en verde"
real n-3b "${E[@]}" "${BASE[@]}"; a=$RC; real n-3c "${E[@]}" "${LIMP[@]}"; [ "$a$RC" = 00 ]; si $? "y lo siguiente, sin casillas, tambien"
# Tapar la copia con basura nada mas subirla (si se puede, en el mismo segundo) y esconderla despues.
cat > "$W/falso/restic" <<OTRO
#!/usr/bin/env bash
[ "\$1" = backup ] || exec "$HERR/restic" "\$@"
sleep "\$(awk -v n="\$(/usr/bin/date +%N)" 'BEGIN { printf "%.3f", (1e9 - n) / 1e9 + 0.05 }')"
"$HERR/restic" "\$@"; r=\$?
i="\$(ls -t "$W/minio/estreno/snapshots" | head -n 1)"; echo "\$i" > "$W/tapada.txt"
head -c 300 /dev/urandom | MC_CONFIG_DIR="$W/mcl" mc pipe --quiet "l/estreno/snapshots/\$i" >/dev/null 2>&1
exit \$r
OTRO
chmod +x "$W/falso/restic"; real n-t "${E[@]}" PATH="$W/falso:$PATH" "${BASE[@]}"; rm "$W/falso/restic"; TAPADA="$(sed -n 's/.*guardada y cifrada: //p' "$W/reg/n-t.log")"; i="$(cat "$W/tapada.txt")"
# "2 1": el archivo de la copia tiene dos versiones, las dos del mismo segundo.
v="$(MC_CONFIG_DIR="$W/mcl" mc ls --versions --json "l/estreno/snapshots/$i" 2>/dev/null | jq -rs 'map(.lastModified[0:19]) | "\(length) \(unique | length)"')"; mismo="en el mismo segundo"; [ "${v#* }" = 1 ] || mismo="un segundo despues"
real n-t1 "${E[@]}" "${BASE[@]}"; [ $RC -ne 0 ] && ! dice ALERTA && dice 'no se pudo leer la lista de copias'; a=$?   # con la basura a la vista: rojo suelto
MC_CONFIG_DIR="$W/mcl" mc rm --quiet "l/estreno/snapshots/$i" >/dev/null 2>&1; real n-t2 "${E[@]}" "${BASE[@]}"; b=$RC
real n-r "${E[@]}" "$S/rescatar-escondidos.sh" "$TAPADA" "$W/n-r"; [ "${v% *}$a$b$RC" = 2000 ] && [ "${i:0:8}" = "$TAPADA" ] && dice "la copia $TAPADA viene entera" && RESTIC_REPOSITORY="$W/n-r" rs restore "$TAPADA" --target "$W/n-r-fuera" >/dev/null 2>&1 && [ -s "$(find "$W/n-r-fuera" -name cambia.bin)" ]
si $? "una copia tapada con basura $mismo de subirla, y luego escondida: con su numero sale la buena, no la basura"
# Con esa copia escondida debajo, cuatro dias sin GitHub de verdad: la casilla del 3 no acepta el hueco.
Z=$(($(date +%s) + 4 * D)); corre n-h1 "$Z" "${E[@]}" "${BASE[@]}"; alerta 'no hay copias de base entre el'; a=$?; corre n-h2 $((Z + 60)) "${E[@]}" "${ARCH[@]}"; corre n-h3 $((Z + 6 * H)) "${E[@]}" "${BASE[@]}"; alerta '.*hueco ya avisado'; b=$?
corre n-h4 $((Z + 6 * H + 120)) "${E[@]}" PRIMERA_LIMPIEZA=si "${LIMP[@]}"; [ "$a$b" = 00 ] && alerta '.*hueco ya avisado' && dice 'la casilla no sirve \(debajo, en el bucket, hay [0-9]+ copias o listas escondidas o tapadas, subidas despues del'
si $? "y con esa copia escondida debajo, cuatro dias sin GitHub: la casilla no acepta el hueco (lo dicen las versiones del bucket)"
# Y el ladron lo esconde todo; el dueño marca otra vez las tres casillas.
MC_CONFIG_DIR="$W/mcl" mc rm --quiet --recursive --force l/estreno/snapshots/ >/dev/null 2>&1
real n-4 "${E[@]}" CREAR_ALMACEN=si "${BASE[@]}"; alerta "no habia ninguna copia anterior de 'base'" && dice "la casilla 'primera vez' no cuenta: debajo, en el bucket, hay [0-9]* copias"; a=$?
real n-5 "${E[@]}" PRIMERA_VEZ=si "${ARCH[@]}"; alerta "no habia ninguna copia anterior de 'archivos'" && dice 'no cuenta'; b=$?
real n-6 "${E[@]}" PRIMERA_LIMPIEZA=si "${LIMP[@]}"; alerta 'no esta la lista' && dice 'la casilla no sirve' && dice 'no es la primera limpieza'; c=$?
real n-6b "${E[@]}" "${BASE[@]}"; [ "$a$b$c" = 000 ] && alerta 'no hay copias de base antes del'; si $? "esconde todas las copias y las listas del bucket: las tres casillas de 'primera vez' no cuentan y los trabajos siguen avisando"
MC_CONFIG_DIR="$W/mcl" mc rm --quiet l/estreno/config >/dev/null 2>&1
real n-7 "${E[@]}" CREAR_ALMACEN=si "${BASE[@]}"; [ $RC -ne 0 ] && dice 'debajo hay uno escondido' && ! MC_CONFIG_DIR="$W/mcl" mc stat l/estreno/config >/dev/null 2>&1; si $? "esconde el config del bucket: con 'primera vez' marcada NO se crea otro almacen encima"
# Lo que SI acepta, en un bucket de verdad donde la limpieza ya quito copias viejas (quedan debajo, escondidas por ella).
E=(env B2_BUCKET=dos RESTIC_REPOSITORY="s3:$B2_PUNTO/dos")
real d-1 "${E[@]}" "${BASE[@]}"; a=$RC; real d-2 "${E[@]}" "${ARCH[@]}"; b=$RC; real d-3 "${E[@]}" "${LIMP[@]}"; c=$RC
n="$(MC_CONFIG_DIR="$W/mcl" mc ls --versions --json --recursive l/dos/snapshots/ 2>/dev/null | jq -s 'map(select(.isDeleteMarker == true)) | length')"
Z=$(($(date +%s) + 2 * D + 6 * H)); corre d-4 "$Z" "${E[@]}" "${BASE[@]}"; alerta 'no hay copias de base entre el'; d=$?; corre d-5 $((Z + 60)) "${E[@]}" "${ARCH[@]}"; corre d-6 $((Z + 6 * H)) "${E[@]}" "${BASE[@]}"; alerta '.*hueco ya avisado'; e=$?
corre d-7 $((Z + 6 * H + 120)) "${E[@]}" PRIMERA_LIMPIEZA=si "${LIMP[@]}"; g=$RC; dice 'se acepto SOLO esto: un hueco sin copias de base.*se miro que en el bucket no hay nada escondido ni tapado de despues del' || g=9
corre d-8 $((Z + 12 * H)) "${E[@]}" "${BASE[@]}"; [ "$a$b$c$d$e$g$RC" = 0000000 ] && [ "${n:-0}" -gt 0 ]; si $? "dos dias sin GitHub en un bucket de verdad: la casilla acepta el hueco aunque debajo esten las ${n:-0} copias viejas que quito la limpieza (son de antes de su lista)"

echo "== nombres plantados: el ladron sube archivos con el nombre que quiere"
# Un S3 con nombres planos, como los de Backblaze: aquí caben a la vez "config" y "config/x".
PN=$((PM + 1)); PQ=$((PM + 2)); PC=$((PM + 3)); A="$(printf 'a%.0s' {1..64})"; V=-v2027-01-01-000000-000
python3 -I "$AQUI/s3-plano.py" "$PN" >/dev/null 2>"$W/plano.log" & procesos+=($!)
python3 -I "$AQUI/s3-de-paso.py" "$PQ" "$PM" calla >/dev/null 2>"$W/calla.log" & procesos+=($!)
python3 -I "$AQUI/s3-de-paso.py" "$PC" "$PM" corta >/dev/null 2>"$W/corta.log" & procesos+=($!)
sleep 1
en() { E=(env "B2_PUNTO=http://127.0.0.1:$1" "B2_BUCKET=$2" "RESTIC_REPOSITORY=s3:http://127.0.0.1:$1/$2"); }   # en PUERTO BUCKET: los trabajos, contra ese bucket
subir() { curl -sS -o /dev/null -X PUT "${@:2}" --data-binary @- "http://127.0.0.1:$PN/plano/$(python3 -I -c 'import sys, urllib.parse as u; print(u.quote(sys.argv[1], safe="/"))' "$1")"; }
curl -sS -o /dev/null -X PUT "http://127.0.0.1:$PN/plano"; en "$PN" plano
( export RCLONE_CONFIG=/dev/null RCLONE_S3_PROVIDER=Other RCLONE_S3_ENDPOINT="http://127.0.0.1:$PN" RCLONE_S3_ACCESS_KEY_ID=llaveb2 RCLONE_S3_SECRET_ACCESS_KEY=x RCLONE_S3_REGION=us-east-1 RCLONE_S3_NO_CHECK_BUCKET=true; rclone copy "$W/sano" :s3:plano --transfers 16 ) >"$W/plano-sube.log" 2>&1; a=$?
real p-1 "${E[@]}" "${BASE[@]}"; b=$RC; real p-2 "${E[@]}" "${ARCH[@]}"; c=$RC; real p-3 "${E[@]}" "${LIMP[@]}"; [ "$a$b$c$RC" = 0000 ]; si $? "un domingo normal en un S3 de nombres planos"
real p-4 "${E[@]}" "${BASE[@]}"; UNA="$(sed -n 's/.*guardada y cifrada: //p' "$W/reg/p-4.log")"; larga="$("${E[@]}" AWS_ACCESS_KEY_ID=x AWS_SECRET_ACCESS_KEY=x RESTIC_PASSWORD="$RESTIC_CLAVE" restic snapshots --json | jq -r --arg n "$UNA" '.[].id | select(startswith($n))')"
sleep 1.1; real p-5 "${E[@]}" "$S/rescatar-escondidos.sh" "$(date -u +%FT%TZ)" "$W/p-limpio"; a=$RC; real p-6 "${E[@]}" "$S/rescatar-escondidos.sh" "$UNA" "$W/p-limpio-una"; [ "$a$RC" = 00 ]; si $? "los dos rescates, sin nada plantado: completos"
while IFS= read -r n; do echo basura | subir "$n"; done <<OTRO
nota$V
config$V
keys/$A$V
index/$A$V
snapshots/$A$V
snapshots/$larga-v2020-01-01-000000-000
data/aa/$A$V
locks/$A$V
prueba-de-borrado$V.txt
snapshots
data
data/aa
/config
config/x
snapshots//$A
snapshots/
../../fuera
snapshots/../../fuera
snapshots／$A
．．/x
-rf --delete
snapshots/*[a]?{}
ñandú 😀/a b.txt
$(printf 'x%.0s' {1..900})
data/zz/$A
data/aa/$A
OTRO
echo basura | subir $'snapshots/dos\nlineas'; echo basura | subir $'malo\x01'
echo basura | subir "data/bb/${A//a/b}" -H 'x-amz-server-side-encryption-customer-algorithm: AES256'   # cerrado con llave de quien lo subio: se ve, pero no se deja bajar
echo basura | subir "keys/${A//a/f}" -H 'x-amz-server-side-encryption-customer-algorithm: AES256'
python3 -I - "$W"/sano/keys/* "$W/llaves-de-otro" <<'FIN'
import hashlib, json, os, sys
# Llaves como las de restic, cada una con la huella de lo suyo por nombre, pero de otra contraseña. Van
# después de la buena, que es la primera que prueban los trabajos: a ellos no los paran.
buena = open(sys.argv[1], "rb").read(); k = json.loads(buena); os.makedirs(sys.argv[2]); n = i = 0
while n < 30:
    i += 1; k["hostname"] = f"otro{i}"; d = k["data"]; k["data"] = d[4:-4] + d[:4] + d[-4:] if i % 5 else "roto"
    t = json.dumps(k).encode(); h = hashlib.sha256(t).hexdigest()
    if h > hashlib.sha256(buena).hexdigest(): open(f"{sys.argv[2]}/{h}", "wb").write(t); n += 1
FIN
for l in "$W/llaves-de-otro"/*; do subir "keys/${l##*/}" < "$l"; done
echo basura | subir "snapshots/${UNA}${A:8}" -H 'x-amz-server-side-encryption-customer-algorithm: AES256'; curl -sS -o /dev/null -X DELETE "http://127.0.0.1:$PN/plano/snapshots/${UNA}${A:8}"
seq -f 'url = "http://127.0.0.1:'"$PN"'/plano/snapshots/'"$A"'-v2027-01-01-000000-%03g"' 1 999 | sed 's/$/\nrequest = PUT\ndata = x\noutput = \/dev\/null/' > "$W/muchos.txt"; curl -sS --config "$W/muchos.txt" >/dev/null 2>&1
sleep 1.1; real p-7 "${E[@]}" "$S/rescatar-escondidos.sh" "$(date -u +%FT%TZ)" "$W/p-plantado"; [ $RC -eq 0 ] && dice 'entero y completo' && diff -r "$W/p-limpio" "$W/p-plantado" >/dev/null; si $? "con treinta nombres plantados y mil mas: el rescate por hora trae lo mismo que sin ellos, archivo por archivo"
real p-8 "${E[@]}" "$S/rescatar-escondidos.sh" "$UNA" "$W/p-plantado-una"; [ $RC -eq 0 ] && dice "la copia $UNA viene entera" && diff -r -x index "$W/p-limpio-una" "$W/p-plantado-una" >/dev/null; si $? "y por numero, tambien (el indice lo rehace el rescate cada vez)"
real p-9 "${E[@]}" "${BASE[@]}"; a=$RC; real p-10 "${E[@]}" "${ARCH[@]}"; b=$RC; real p-11 "${E[@]}" "${LIMP[@]}"; c=$RC; real p-12 "${E[@]}" "$S/ver-copias.sh"; [ "$a$b$c$RC" = 0000 ]; si $? "y los trabajos 1, 2, 3 y 6 siguen en verde, sin falsas alarmas"
# Backblaze no deja seguir una lista desde un nombre de 1024 letras (publicado; el de mentira hace lo mismo): mil cien de esos,
# subidos y escondidos en dos carpetas, y otros mil que empiezan como una copia de verdad. Y las paginas de la lista, de tres
# en tres: cortadas entre una copia y su borrado, que es donde Backblaze dice que es la ultima la que no lo es.
z="$(printf 'z%.0s' {1..1008})"
for m in PUT DELETE; do for c in "snapshots/${z:4}" "index/$z" "snapshots/${larga:0:63}/${z:68}"; do seq -f "url = \"http://127.0.0.1:$PN/plano/$c%010g\"" 1 1100 | sed "s/\$/\nrequest = $m\noutput = \/dev\/null/"; done; done > "$W/largos.txt"; curl -sS --config "$W/largos.txt" >/dev/null 2>&1
real p-16 "${E[@]}" "${BASE[@]}"; a=$RC; real p-17 "${E[@]}" "${ARCH[@]}"; b=$RC; real p-18 "${E[@]}" "${LIMP[@]}"; c=$RC; real p-19 "${E[@]}" "$S/ver-copias.sh"
[ "$a$b$c$RC" = 0000 ] && sleep 1.1 && real p-20 "${E[@]}" VERSIONES_PAGINA=3 "$S/rescatar-escondidos.sh" "$(date -u +%FT%TZ)" "$W/p-largos" && dice 'entero y completo' && real p-21 "${E[@]}" "$S/rescatar-escondidos.sh" "$UNA" "$W/p-largos-una" && dice "la copia $UNA viene entera"; si $? "miles de nombres de 1024 letras, subidos y escondidos: los trabajos en verde, y los dos rescates, enteros"
echo basura | subir "snapshots/${A//a/c}/x"; sleep 1.1; real p-14 timeout 60 "${E[@]}" "$S/rescatar-escondidos.sh" "$(date -u +%FT%TZ)" "$W/p-dentro"; [ $RC -eq 0 ] && dice 'entero y completo'; a=$?; real p-15 timeout 60 "${E[@]}" "$S/ver-copias.sh"; [ $RC -ne 0 ] && [ $a = 0 ]; si $? "un archivo metido dentro de una copia que no existe: los trabajos salen en rojo, y el rescate sale entero"
curl -sS -o /dev/null -X DELETE "http://127.0.0.1:$PN/plano/snapshots/$larga"; echo basura | subir "snapshots/$larga"; curl -sS -o /dev/null -X DELETE "http://127.0.0.1:$PN/plano/snapshots/$larga"
real p-13 "${E[@]}" "$S/rescatar-escondidos.sh" "$UNA" "$W/p-escondida"; [ $RC -eq 0 ] && dice "la copia $UNA viene entera"; si $? "y si ademas esconde y tapa esa copia, por numero sale la buena"
python3 -I "$AQUI/versiones-al-azar.py" "$S/versiones.py" "$AQUI/s3-plano.py" $((PM + 4)) 3 > "$W/reg/azar.log" 2>&1; si $? "la lista de versiones, contra la verdad, con cientos de nombres plantados al azar y paginas de 1 a 1000"
a=0; while IFS= read -r m; do grep -qF -- "$m" "$G" || { echo "        falta en RESTAURAR.md: $m"; false; } || a=9; done < <(grep -oE '(falla|echo|paso) "[^"]*"' "$S/rescatar-escondidos.sh" | grep -v 'mirando el bucket' | sed -E 's/^(falla|echo|paso) "(OJO: |\$n )?//; s/"$//; s/ .?\$\{?[A-Za-z_0-9]+\}?.*//; s/ ?[$.:(].*//; s/ +$//' | awk 'length > 8'; grep -oE 'f"(abriendo|bajando) [a-z ]+' "$S/versiones.py" | sed 's/^f"//'; printf '%s\n' 'mirando ...' 'no cabe en el disco de este equipo' 'se lleno el disco del equipo' 'En este equipo hay otro disco con sitio' 'Backblaze ya no deja bajar mas')
[ "$a" = 0 ]; si $? "todo lo que puede decir el rescate esta en RESTAURAR.md"

echo "== si Backblaze no enseñara lo que hay debajo"
bucket_nuevo mudo; en "$PQ" mudo
real q-1 "${E[@]}" CREAR_ALMACEN=si "${BASE[@]}"; [ $RC -ne 0 ] && dice 'Backblaze no enseña lo que esta escondido.*no se crea un almacen nuevo.*NO SIGAS' && ! ladron stat l/mudo/config >/dev/null 2>&1; si $? "el primer dia: el trabajo 1 se para antes de crear nada y dice NO SIGAS"
en "$PM" mudo; real q-2 "${E[@]}" CREAR_ALMACEN=si "${BASE[@]}"; a=$RC; en "$PQ" mudo; real q-3 "${E[@]}" PRIMERA_VEZ=si "${ARCH[@]}"; [ "$a" = 0 ] && alerta "no habia ninguna copia anterior" && dice "no cuenta esta vez: no se pudo mirar .*Backblaze no enseña"; b=$?
real q-4 "${E[@]}" PRIMERA_LIMPIEZA=si "${LIMP[@]}"; [ $b = 0 ] && alerta 'no esta la lista.*no se pudo mirar si en el bucket hay copias o listas escondidas: Backblaze no enseña'; si $? "y si callara despues, las casillas del 2 y del 3 no cuentan"
cuenta() { real "$1" "${E[@]}" bash -c 'source "$1/comun.sh"; empezar cuenta; SOLO_MIRAR=si usar_restic; revisar_copias "$(date +%s)" || true; echo "debajo: $(escondido "$2")"' _ "$S" "${2:-0}"; sed -n 's/^debajo: //p' "$W/reg/$1.log"; }
en "$PM" mudo; a="$(cuenta q-5)"; en "$PQ" mudo; b="$(cuenta q-6)"; [ "$a:$b" = "0:" ]; si $? "un almacen con una sola copia: con el bucket normal se puede mirar (0 debajo); con el que calla, no (nunca dice 0)"
echo x | ladron pipe --quiet "l/mudo/locks/$A$V" >/dev/null 2>&1; [ -z "$(cuenta q-7)" ]; si $? "ni aunque alguien suba un candado con nombre de version escondida"; ladron rm --quiet "l/mudo/locks/$A$V" >/dev/null 2>&1
# El hueco fabricado (esconder ocho copias y esperar a que el dueño marque la casilla), con el bucket que calla.
desde_sano() { env MC_CONFIG_DIR="$W/mc" mc mb --with-lock "m/$1" >/dev/null 2>&1; env MC_CONFIG_DIR="$W/mc" mc mirror --quiet "$W/sano" "m/$1" >/dev/null 2>&1; en "$PM" "$1"
  real "$1-1" "${E[@]}" "${BASE[@]}"; a=$RC; real "$1-2" "${E[@]}" "${ARCH[@]}"; b=$RC; real "$1-3" "${E[@]}" "${LIMP[@]}"; [ "$a$b$RC" = 000 ] || echo "  MAL   el domingo de $1"; HOY="$(date +%s)"; sleep 1.1; }
ultimas() { "${E[@]}" AWS_ACCESS_KEY_ID="$B2_LLAVE_ID" AWS_SECRET_ACCESS_KEY="$B2_LLAVE_SECRETA" RESTIC_PASSWORD="$RESTIC_CLAVE" restic snapshots --tag base --json | jq -r --argjson n "$1" 'sort_by(.time)[-$n:][].id'; }
desde_sano falso; HOY_FALSO=$HOY; for k in 1 2 3 4 5 6 7 8; do corre "q-c$k" $((HOY + k * 6 * H)) "${E[@]}" "${BASE[@]}"; done; corre q-ca $((HOY + 44 * H)) "${E[@]}" "${ARCH[@]}"
ultimas 8 | while read -r i; do ladron rm --quiet "l/falso/snapshots/$i" >/dev/null 2>&1; done
en "$PQ" falso; corre q-8 $((HOY + 54 * H)) "${E[@]}" "${BASE[@]}"; alerta '.*no hay copias de base entre el'; a=$?; corre q-9 $((HOY + 54 * H + 600)) "${E[@]}" PRIMERA_LIMPIEZA=si "${LIMP[@]}"; [ $a = 0 ] && alerta '.*no se pudo mirar si en el bucket hay copias o listas escondidas: Backblaze no enseña' && ! dice 'se acepto'; si $? "un hueco fabricado escondiendo ocho copias: con el bucket que calla, la casilla del 3 no lo acepta"
en "$PM" falso; corre q-10 $((HOY + 54 * H + 700)) "${E[@]}" PRIMERA_LIMPIEZA=si "${LIMP[@]}"; alerta '.*la casilla no sirve \(debajo, en el bucket, hay 8 copias'; si $? "y con el normal, tampoco, y dice cuantas hay debajo"

# A los 400 dias el archivo de prueba se borra de verdad. Desde entonces se prueba con los candados que restic quita ("falso" nunca lo tuvo).
real q-11 "${E[@]}" bash -c 'source "$1/comun.sh"; empezar x; SOLO_MIRAR=si usar_restic; bucket; probar_debajo; cat "$TRABAJO/con.txt"' _ "$S"; [ $RC -eq 0 ] && dice 'un candado que restic ya quito'; si $? "sin el archivo de prueba, lo mismo se prueba con un candado quitado"

echo "== copias subidas dos veces por un corte de internet"
bucket_nuevo corte; en "$PC" corte
real c-1 "${E[@]}" CREAR_ALMACEN=si "${BASE[@]}"; a=$RC; real c-2 "${E[@]}" PRIMERA_VEZ=si "${ARCH[@]}"; b=$RC; real c-3 "${E[@]}" PRIMERA_LIMPIEZA=si "${LIMP[@]}"
n="$(ladron ls --versions --json --recursive l/corte/ 2>/dev/null | jq -rs 'map(select(.key | test("^(config|(keys|snapshots)/)"))) | group_by(.key) | map(select(length > 1)) | length')"
[ "$a$b$RC" = 000 ] && [ "$n" = 3 ]; si $? "el primer dia, con el config, la llave y la primera copia subidos dos veces ($n de 3): las tres casillas valen igual"
desde_sano repe; a="$(cuenta c-4)"; ultimas 1 > "$W/repe.txt"; i="$(cat "$W/repe.txt")"
"${E[@]}" AWS_ACCESS_KEY_ID="$B2_LLAVE_ID" AWS_SECRET_ACCESS_KEY="$B2_LLAVE_SECRETA" RESTIC_PASSWORD="$RESTIC_CLAVE" restic cat config >/dev/null 2>&1
ladron cat "l/repe/snapshots/$i" > "$W/buena.bin" 2>/dev/null; ladron pipe --quiet "l/repe/snapshots/$i" < "$W/buena.bin" >/dev/null 2>&1; b="$(cuenta c-5)"
Z=$((HOY + 2 * D + 6 * H)); corre c-6 "$Z" "${E[@]}" "${BASE[@]}"; alerta 'no hay copias de base entre el'; c=$?; corre c-7 $((Z + 60)) "${E[@]}" "${ARCH[@]}"; corre c-8 $((Z + 6 * H)) "${E[@]}" "${BASE[@]}"
corre c-9 $((Z + 6 * H + 120)) "${E[@]}" PRIMERA_LIMPIEZA=si "${LIMP[@]}"; [ "$c$RC" = 00 ] && [ "$a" = "$b" ] && dice 'se acepto SOLO esto: un hueco sin copias de base'; si $? "la ultima copia subida dos veces, y luego dos dias sin GitHub: la casilla del 3 acepta el hueco ($a debajo antes, $b despues)"
# Y no sirve para esconder: solo se perdona si lo de debajo es igual a lo que se ve y eso es lo bueno.
desde_sano tapa; a="$(cuenta c-10)"; ultimas 3 > "$W/tapa.txt"; i="$(sed -n 1p "$W/tapa.txt")"; j="$(sed -n 2p "$W/tapa.txt")"; k="$(sed -n 3p "$W/tapa.txt")"
ladron cat "l/tapa/snapshots/$i" > "$W/i.bin" 2>/dev/null; ladron pipe --quiet "l/tapa/snapshots/$i" < "$W/i.bin" >/dev/null 2>&1; ladron rm --quiet "l/tapa/snapshots/$i" >/dev/null 2>&1; b="$(cuenta c-11)"   # la repite y luego la esconde
ladron cat "l/tapa/snapshots/$j" > "$W/j.bin" 2>/dev/null; head -c "$(stat -c %s "$W/j.bin")" /dev/urandom > "$W/mala.bin"; for x in 1 2; do ladron pipe --quiet "l/tapa/snapshots/$j" < "$W/mala.bin" >/dev/null 2>&1; done; c="$(cuenta c-12)"   # la tapa dos veces con la misma basura, del mismo tamaño
ladron rm --quiet "l/tapa/snapshots/$j" >/dev/null 2>&1; ladron pipe --quiet "l/tapa/snapshots/$j" < "$W/mala.bin" >/dev/null 2>&1; ladron pipe --quiet "l/tapa/snapshots/$j" < "$W/j.bin" >/dev/null 2>&1; d="$(cuenta c-13)"   # y pone otra vez la buena encima de la basura
h="$(ladron ls --versions --json "l/tapa/snapshots/$k" 2>/dev/null | jq -rs '.[0].lastModified | gsub("[:.]"; "") | .[0:10] + "-" + .[11:17] + "-" + (.[17:20] | rtrimstr("Z"))')"
ladron cat "l/tapa/snapshots/$k" > "$W/k.bin" 2>/dev/null; ladron rm --quiet "l/tapa/snapshots/$k" >/dev/null 2>&1; ladron pipe --quiet "l/tapa/snapshots/$k-v$h" < "$W/k.bin" >/dev/null 2>&1; e="$(cuenta c-14)"   # la esconde y pone un archivo a la vista que se llama como su version escondida
[ "$b" -gt "$a" ] && [ "$c" -gt "$b" ] && [ "$d" -gt "$b" ] && [ "$e" -gt "$d" ]; si $? "y no sirve para esconder: repetida y escondida, tapada con basura del mismo tamaño o con un nombre imitado, todo cuenta ($a, $b, $c, $d, $e)"

real c-15 "${E[@]}" "$S/rescatar-escondidos.sh" "$k" "$W/c-15"; [ $RC -eq 0 ] && dice "la copia $k viene entera"; si $? "y la que tiene al lado un archivo con el nombre exacto de su version escondida se rescata por numero: sale la buena"

echo "== lo que un ladron planta para romper el rescate, con los trabajos en verde"
rescates() { # rescates NOMBRE HORA NUMERO: por hora y por numero, los dos enteros
  real "$1-hora" "${E[@]}" "$S/rescatar-escondidos.sh" "$2" "$W/$1-hora"; [ $RC -eq 0 ] && dice 'entero y completo' || return 1
  real "$1-num" "${E[@]}" "$S/rescatar-escondidos.sh" "$3" "$W/$1-num"; [ $RC -eq 0 ] && dice "la copia $3 viene entera" || return 1
  RESTIC_REPOSITORY="$W/$1-num" rs restore "$3" --target "$W/$1-fuera" >/dev/null 2>&1 && [ -s "$(find "$W/$1-fuera" -name cambia.bin)" ]; }
primero() { ladron ls --json --recursive "l/$1/$2/" 2>/dev/null | jq -rs --arg c "$2" 'sort_by(-.size)[0].key | $c + "/" + ltrimstr($c + "/")'; }
# Lo mismo que habia, vuelto a subir con una etiqueta que dice otra huella (md5chksum). restic no la mira; rclone, si.
desde_sano marca; i="$(ultimas 1)"
for n in config "$(primero marca keys)" "$(primero marca index)" "$(primero marca data)" "snapshots/$i"; do ladron cat "l/marca/$n" > "$W/m.bin" 2>/dev/null; ladron cp --quiet --attr 'md5chksum=AAAAAAAAAAAAAAAAAAAAAA==' "$W/m.bin" "l/marca/$n" >/dev/null 2>&1; done
v="$(ladron stat --json l/marca/config | jq -r '.metadata | with_entries(.key |= ascii_downcase) | ."x-amz-meta-md5chksum"')"
real m-1 "${E[@]}" "${BASE[@]}"; a=$RC; real m-2 "${E[@]}" "${ARCH[@]}"; b=$RC; real m-3 "${E[@]}" "${LIMP[@]}"; c=$RC; sleep 1.1
[ "$a$b$c" = 000 ] && [ "$v" = 'AAAAAAAAAAAAAAAAAAAAAA==' ] && rescates marca "$(sed -n 's/.*hora buena para un rescate: //p' "$W/reg/m-3.log")" "${i:0:8}"; si $? "el config, la llave, un indice, un bulto y una copia con una etiqueta de huella falsa: los trabajos en verde, y los dos rescates, enteros"
# Copias firmadas de verdad, que la limpieza ya habia quitado, vueltas a subir: sus bultos ya no estan. Y sus indices.
desde_sano viejas
quitadas() { ladron ls --versions --json --recursive "l/viejas/$1/" 2>/dev/null | jq -r 'select(.isDeleteMarker == true) | .key | split("/")[-1]' | sort -u; }
devuelve() { local v; v="$(ladron ls --versions --json "l/viejas/$1" 2>/dev/null | jq -rs 'map(select(.isDeleteMarker != true)) | sort_by(.lastModified)[0].versionId')"; ladron cat --version-id "$v" "l/viejas/$1" > "$W/m.bin" 2>/dev/null; ladron pipe --quiet "l/viejas/$1" < "$W/m.bin" >/dev/null 2>&1; }
quitadas snapshots > "$W/v-copias.txt"; quitadas index > "$W/v-indices.txt"
real o-0 "${E[@]}" "${BASE[@]}"; i="$(sed -n 's/.*guardada y cifrada: //p' "$W/reg/o-0.log")"; sleep 1.1; real o-1 "${E[@]}" "$S/rescatar-escondidos.sh" "$(date -u +%FT%TZ)" "$W/o-limpio"; a=$RC
for n in 1 9; do devuelve "snapshots/$(sed -n ${n}p "$W/v-copias.txt")"; done; sleep 1.1; H1="$(date -u +%FT%TZ)"
while read -r n; do devuelve "index/$n"; done < <(head -n 5 "$W/v-indices.txt"); sleep 1.1; H2="$(date -u +%FT%TZ)"; sleep 1.1
real o-2 "${E[@]}" "${BASE[@]}"; b=$RC; real o-3 "${E[@]}" "${ARCH[@]}"; c=$RC; real o-4 "${E[@]}" "$S/rescatar-escondidos.sh" "$H1" "$W/o-copias"; d=$RC; dice 'se dejaron fuera 2 copias que se veian a esa hora y no estan en la lista de la limpieza' || d=9
diff -r "$W/o-limpio" "$W/o-copias" >/dev/null || d=8; [ "$a$b$c$d" = 0000 ]; si $? "dos copias viejas que la limpieza ya habia quitado, vueltas a subir: los trabajos en verde, y el rescate las aparta, lo dice y trae lo mismo que sin ellas"
rescates o-indices "$H2" "$i"; si $? "y cinco indices viejos ademas, que nombran bultos que ya no existen: los dos rescates, enteros"
# Esconderlo todo justo en el segundo de la "hora buena", dejar a la vista basura que se llama como la
# huella de lo que lleva dentro, y ponerlo todo otra vez enseguida.
desde_sano segundo; i="$(ultimas 1)"; ladron mirror --quiet l/segundo "$W/segundo" >/dev/null 2>&1; for n in config keys index snapshots data; do ladron rm --quiet --recursive --force "l/segundo/$n" >/dev/null 2>&1; done
: > "$W/basura.txt"; for n in keys index snapshots; do for k in '' corto '{"version":2}' "$(head -c 400 /dev/urandom | base64 -w 0)"; do printf '%s' "$k" > "$W/m.bin"; x="l/segundo/$n/$(sha256sum < "$W/m.bin" | cut -c1-64)"; ladron pipe --quiet "$x" < "$W/m.bin" >/dev/null 2>&1; echo "$x" >> "$W/basura.txt"; done; done
sleep 1.1; H1="$(date -u +%FT%TZ)"; sleep 1.1; xargs -n 12 env MC_CONFIG_DIR="$W/mcl" mc rm --quiet < "$W/basura.txt" >/dev/null 2>&1; ladron mirror --quiet "$W/segundo" l/segundo >/dev/null 2>&1; real s-1 "${E[@]}" "${BASE[@]}"; a=$RC; real s-2 "${E[@]}" "${ARCH[@]}"; b=$RC; real s-3 "${E[@]}" "${LIMP[@]}"
[ "$a$b$RC" = 000 ] && rescates segundo "$H1" "${i:0:8}"; si $? "todo escondido justo a la hora del rescate, con basura en su lugar, y repuesto enseguida: los trabajos en verde, y el rescate con esa hora, entero"
printf '#!/usr/bin/env bash\necho Avail; echo 100000000\n' > "$W/falso/df"; chmod +x "$W/falso/df"; real s-4 "${E[@]}" PATH="$W/falso:$PATH" "$S/rescatar-escondidos.sh" "$H1" "$W/s-4"; rm "$W/falso/df"; [ $RC -eq 0 ] && dice 'no caben en este disco' && dice 'entero y completo'; si $? "y si no hay sitio para todos los bultos, baja solo los que hacen falta"

echo "== el ladron llena el almacen de basura: el rescate no se ahoga, y si el disco no da, dice como seguir"
# Rescatar en un disco de 60 MB, con mucha más basura de la que cabe en todas las carpetas: archivos chicos y enormes, con nombres
# de los que pone restic, con las ocho letras de una copia de verdad, con la huella de lo suyo por nombre, y cosas firmadas de
# verdad puestas donde no van. "pico" corre algo como "real" y deja en PICO lo más que llegó a ocuparse en ese disco, en KB.
mkdir "$W/chico" "$W/casa"
disco() { ! mountpoint -q "$W/chico" || umount "$W/chico"; [ -z "${1:-}" ] || mount -t tmpfs -o "size=$1" tmpfs "$W/chico"; }
pico() { local m; : > "$W/corre"; ( p=0; while [ -e "$W/corre" ]; do x="$(df --output=used -k "$W/chico" | tail -n 1)"; [ "$x" -le "$p" ] || p=$x; echo "$p" > "$W/pico"; sleep 0.1; done ) & m=$!; real "$@"; rm "$W/corre"; wait $m; PICO="$(cat "$W/pico")"; }
desde_sano lleno; i="$(ultimas 1)"; TOPE=$(($(du -sk "$W/sano/" | cut -f1) + 15000)); H0="$(sed -n 's/.*hora buena para un rescate: //p' "$W/reg/lleno-3.log")"
python3 -I - "$W/basura" "$i" <<'OTRO'
import hashlib, os, sys
d, buena = sys.argv[1:]; azar = os.urandom
def pon(c, b, n=None): os.makedirs(f"{d}/{c}", exist_ok=True); open(f"{d}/{c}/{n or hashlib.sha256(b).hexdigest()}", "wb").write(b)
for _ in range(70): pon("snapshots", azar(999_000), azar(32).hex()); pon("snapshots", azar(999_000), buena[:8] + azar(28).hex()); pon("data/aa", azar(999_000))
for _ in range(1500): pon("snapshots", azar(440)); pon("snapshots", azar(440), buena[:8] + azar(28).hex()); pon("index", azar(700))
for _ in range(5): pon("index", azar(15_000_000))
for _ in range(60): pon("keys", azar(300_000)); pon("locks", azar(300_000)); pon("keys", azar(450))
for c in ("snapshots", "keys", "locks"): pon(c, bytes(80_000_000) + azar(9))
OTRO
v="$(ladron ls --versions --json --recursive l/lleno/locks/ 2>/dev/null | jq -rs 'map(select(.isDeleteMarker != true))[0] | "\(.versionId) \(.key | split("/")[-1])"')"; ladron cat --version-id "${v% *}" "l/lleno/locks/${v#* }" > "$W/basura/snapshots/${v#* }" 2>/dev/null
n="$(ladron ls --json l/lleno/index/ | jq -r .key | head -n 1)"; ladron cat "l/lleno/index/$n" > "$W/basura/snapshots/$n"; ladron cat "l/lleno/snapshots/$i" > "$W/basura/index/$i"; for x in config "index/$n" "snapshots/$i"; do ladron cat "l/lleno/$x" > "$W/m.bin"; printf 'x' | dd of="$W/m.bin" bs=1 seek=60 conv=notrunc 2>/dev/null; for c in index snapshots; do cp "$W/m.bin" "$W/basura/$c/$(sha256sum < "$W/m.bin" | cut -c1-64)"; done; done
planta() { ladron cp --quiet --recursive "$W/basura/" l/lleno/ >/dev/null 2>&1; }; quita() { (cd "$W/basura" && find . -type f | sed 's#^\./#l/lleno/#') | xargs -n 500 env MC_CONFIG_DIR="$W/mcl" mc rm --quiet >/dev/null 2>&1; }
planta; ladron cat l/lleno/config > "$W/m.bin"; head -c 70000000 /dev/zero | ladron pipe --quiet l/lleno/config >/dev/null 2>&1; ladron pipe --quiet l/lleno/config < "$W/m.bin" >/dev/null 2>&1
sleep 1.1; HV="$(date -u +%FT%TZ)"; sleep 1.1; quita; real l-1 "${E[@]}" "${BASE[@]}"; a=$RC; real l-2 "${E[@]}" "${ARCH[@]}"; b=$RC; real l-3 "${E[@]}" "${LIMP[@]}"; [ "$a$b$RC" = 000 ]; si $? "$(du -sm "$W/basura" | cut -f1) MB de basura en todas las carpetas, subida y escondida: los trabajos en verde (LIMITE conocido)"
HL="$(sed -n 's/.*hora buena para un rescate: //p' "$W/reg/l-3.log")"; E+=(RUNNER_TEMP="$W/chico" HOME="$W/casa"); disco 60m; sleep 1.1
pico l-4 "${E[@]}" "$S/rescatar-escondidos.sh" "$H0" "$W/chico/r"; [ $RC -eq 0 ] && dice 'entero y completo' && [ "$PICO" -lt $TOPE ]; si $? "con la hora de antes, en un disco de 60 MB: entero, y nunca ocupa mas de $PICO KB (el almacen: $(du -sk "$W/sano/" | cut -f1))"; disco 60m
pico l-5 "${E[@]}" "$S/rescatar-escondidos.sh" "$HL" "$W/chico/r"; [ $RC -eq 0 ] && dice 'entero y completo' && [ "$PICO" -lt $TOPE ]; si $? "con la hora buena de despues: igual ($PICO KB)"; disco 60m
pico l-6 "${E[@]}" "$S/rescatar-escondidos.sh" "${i:0:8}" "$W/chico/r"; [ $RC -eq 0 ] && dice "la copia ${i:0:8} viene entera" && [ "$PICO" -lt $TOPE ]; si $? "y por numero, con miles que empiezan por las mismas ocho letras: igual ($PICO KB)"; disco 60m
( while [ ! -e "$W/para" ]; do planta; quita; done ) & m=$!; sleep 2; pico l-7 "${E[@]}" VERSIONES_CADA=0.5 "$S/rescatar-escondidos.sh" "$HV" "$W/chico/r"; : > "$W/para"; wait $m
[ $RC -eq 0 ] && dice 'entero y completo' && [ "$PICO" -lt $TOPE ]; si $? "con una hora en que toda la basura estaba a la vista, y el ladron subiendo mas mientras se rescata: igual ($PICO KB)"
dice '^[0-9:]+  mirando las copias del bucket: [0-9]+ nombres, [0-9]+ son del respaldo'; si $? "y va diciendo por donde va"
disco 20m; pico l-8 "${E[@]}" "$S/bajar-copia.sh" clave; [ $RC -eq 0 ] && dice 'lo escondido SI se ve' && [ "$PICO" -lt 5000 ]; a=$?; pico l-9 "${E[@]}" bash -c 'source "$1/comun.sh"; empezar cuenta; SOLO_MIRAR=si usar_restic; revisar_copias "$(date +%s)" || true; echo "debajo: $(escondido 0)"' _ "$S"; [ "$a" = 0 ] && dice '^debajo: [0-9]{4}$' && [ "$PICO" -lt 5000 ]; si $? "la comprobacion del primer dia y las casillas miran lo mismo sin bajarse nada enorme"

# Cuando lo de verdad no cabe: lo dice siempre igual, y la orden que da para otro disco funciona tal cual sale.
a=0; for x in 400k 1200k 2500k 6m; do for y in "$HL" "${i:0:8}"; do disco $x; real "l-d$x-${y:0:4}" timeout 90 "${E[@]}" "$S/rescatar-escondidos.sh" "$y" "$W/chico/r"
  if [ $RC -eq 0 ] || [ $RC -eq 124 ] || ! dice 'FALLA: (se lleno el disco del equipo: donde esta|no cabe en el disco de este equipo).*Si no cabe en el disco' || dice '(inesperada|esto otra vez|OSError)'; then a=1; echo "        con $x: $(grep -a FALLA "$W/reg/$N.log" | cut -c1-200)"; fi; done; done; [ $a = 0 ]; si $? "discos de 400 KB a 6 MB, por hora y por numero: siempre dice que fue el disco, y a donde ir"
printf '#!/usr/bin/env bash\ncase "$*" in *target*) exec /usr/bin/df "$@";; esac; echo Avail; echo 9000000000\n' > "$W/falso/df"; chmod +x "$W/falso/df"
disco 3500k; real l-10 "${E[@]}" PATH="$W/falso:$PATH" "$S/rescatar-escondidos.sh" "$HL" "$W/chico/r"; [ $RC -eq 1 ] && dice 'se lleno el disco: faltan por bajar [0-9]+ MB' && dice 'FALLA: se lleno el disco del equipo' && ! dice 'esto otra vez'; si $? "si se llena a media bajada: dice cuanto falta, no que sea internet"; rm "$W/falso/df"
o="$(sed -n 's/^    \(scripts\/.*\)/\1/p' "$W/reg/l-10.log")"; real l-11 "${E[@]}" bash -c "cd '$W/repo' && $o"; [ $RC -eq 0 ] && dice "entero y completo en $W/casa/r" && grep -qF '### Si no cabe en el disco' "$G" && grep -qF 'En este equipo hay otro disco con sitio' "$G"; si $? "y la orden que da para el otro disco, pegada tal cual, termina bien: $o"
disco 60m; real l-12 "${E[@]}" BAJAR_EN="$W/chico/copia" "$S/bajar-copia.sh" archivos; [ $RC -eq 1 ] && dice 'FALLA: no cabe en el disco de este equipo.*Si no cabe en el disco'; a=$?; o="$(sed -n 's/^    \(BAJAR_EN=.*\)/\1/p' "$W/reg/l-12.log")"; real l-13 "${E[@]}" bash -c "cd '$W/repo' && $o"; [ $a = 0 ] && [ $RC -eq 0 ] && [ -s "$W/casa/copia-archivos/fijo.bin" ]; si $? "lo mismo al bajar una sola copia: $o"
# Bultos viejos de verdad vueltos a subir pueden no caber: se empieza otra vez solo con los que usan las copias.
mkdir "$W/tres"; ladron ls --json --recursive l/lleno/data/ | jq -r 'select(.size > 100000) | .key | split("/")[-1]' | head -n 3 > "$W/tres.txt"
while read -r x; do ladron cat "l/lleno/data/${x:0:2}/$x" > "$W/tres/$x"; ladron rm --quiet "l/lleno/data/${x:0:2}/$x" >/dev/null 2>&1; done < "$W/tres.txt"; sleep 1.1; H1="$(date -u +%FT%TZ)"; sleep 1.1; while read -r x; do ladron pipe --quiet "l/lleno/data/${x:0:2}/$x" < "$W/tres/$x" >/dev/null 2>&1; done < "$W/tres.txt"
cat > "$W/falso/df" <<OTRO
#!/usr/bin/env bash
d="\${*: -1}"; x=1000000000; [[ "\$d" != */r-vuelta ]] || [ -e "$W/df-ya" ] || [ "\$(find "\$d/data" -type f | wc -l)" -lt 3 ] || { : > "$W/df-ya"; x=10000000; }
echo Avail; echo \$x
OTRO
chmod +x "$W/falso/df"; real l-14 "${E[@]}" PATH="$W/falso:$PATH" "$S/rescatar-escondidos.sh" "$H1" "$W/r-vuelta"; rm "$W/falso/df"; [ $RC -eq 0 ] && dice 'se empieza otra vez, y se bajan solo los que usan las copias' && dice 'entero y completo'; si $? "si lo que se veia no cabe junto con lo que falta: tira lo bajado, baja solo lo que usan las copias, y sale entero"
disco
# Backblaze corta las bajadas al llegar al limite de gasto de la cuenta (el texto es el que se cuenta en internet; aquí lo da el de mentira).
python3 -I "$AQUI/s3-de-paso.py" $((PM + 4)) "$PM" tope >/dev/null 2>"$W/tope.log" & t=$!; sleep 1; en $((PM + 4)) lleno; real l-15 "${E[@]}" "$S/rescatar-escondidos.sh" "$HL" "$W/l-15"; kill $t; [ $RC -eq 1 ] && dice 'FALLA: Backblaze ya no deja bajar mas: se llego al limite de gasto de la cuenta. RESTAURAR.md, parte G' && grep -qF 'Backblaze ya no deja bajar mas' "$G"; si $? "y si Backblaze corta por el limite de gasto: lo dice, y la guia dice que hacer"

echo "== lo que ya va firmado dentro de los bultos: el ladron lo corta sin la contraseña y lo pone donde quiere"
# Cada pedazo de un bulto lleva su firma, y la lista de lo que hay en él (al final, con su largo en claro), la suya. Aquí, todas las
# listas y todos los pedazos sueltos, sacados sin contraseña, en cuatro carpetas. Y otros de 2 MB, como los de un almacén con archivos
# grandes: estos los hace la prueba con la contraseña, que es más rápido que guardar tanto. firmar.py firma lo que se le dé.
cat > "$W/piezas.py" <<'OTRO'
import glob, hashlib, os, struct, sys
d, s = sys.argv[1:]; n = [0, 0]
for f in glob.glob(d + "/data/*/*"):
    b = open(f, "rb").read(); l = struct.unpack("<I", b[-4:])[0]; piezas = [b[-4 - l:-4]] + ([b[:-4 - l]] if l in (32 + 37, 32 + 41) else [])
    for i, p in enumerate(piezas):
        n[i] += 1
        for c in ("snapshots", "index", "keys", "locks"): os.makedirs(f"{s}/{c}", exist_ok=True); open(f"{s}/{c}/{hashlib.sha256(p).hexdigest()}", "wb").write(p)
print(*n)
OTRO
cat > "$W/firmar.py" <<'OTRO'
import base64, hashlib, json, os, sys
from cryptography.hazmat.primitives.ciphers import Cipher, algorithms as a, modes as m
from cryptography.hazmat.primitives.poly1305 import Poly1305
k = json.load(open(sys.argv[1])); x = lambda t: base64.b64decode(t); d, cuantos, largo, claro = sys.argv[2], int(sys.argv[3]), int(sys.argv[4]), sys.argv[5].encode().decode("unicode_escape").encode("latin-1")
os.makedirs(d, exist_ok=True)
for _ in range(cuantos):
    n = os.urandom(16); c = Cipher(a.AES(x(k["encrypt"])), m.CTR(n)).encryptor().update(claro + os.urandom(largo))
    b = n + c + Poly1305.generate_tag(x(k["mac"]["r"]) + Cipher(a.AES(x(k["mac"]["k"])), m.ECB()).encryptor().update(n), c); open(f"{d}/{hashlib.sha256(b).hexdigest()}", "wb").write(b)
OTRO
pon_piezas() { ladron cp --quiet --recursive "$W/piezas/" "l/$1/" >/dev/null 2>&1; }; quita_piezas() { (cd "$W/piezas" && find . -type f | sed "s#^\./#l/$1/#") | xargs -n 500 env MC_CONFIG_DIR="$W/mcl" mc rm --quiet >/dev/null 2>&1; }
desde_sano piezas; i="$(ultimas 1)"; H0="$(sed -n 's/.*hora buena para un rescate: //p' "$W/reg/piezas-3.log")"; RESTIC_REPOSITORY="$W/sano" rs cat masterkey --no-lock > "$W/maestra.json"
real z-0 "${E[@]}" "$S/rescatar-escondidos.sh" "$H0" "$W/z-limpio"; a=$RC; b="$(python3 -I "$W/piezas.py" "$W/sano" "$W/piezas")"; for x in 'snapshots 900000' 'index 2000000'; do python3 "$W/firmar.py" "$W/maestra.json" "$W/piezas/${x% *}" 45 "${x#* }" '\x28\xb5\x2f\xfd' || a=9; done
ladron cat l/piezas/config > "$W/m.bin"; for c in snapshots index; do cp "$W/m.bin" "$W/piezas/$c/$(sha256sum < "$W/m.bin" | cut -c1-64)"; done
pon_piezas piezas; sleep 1.1; HV="$(date -u +%FT%TZ)"; sleep 1.1; real z-r1 "${E[@]}" "${BASE[@]}"; [ $RC -ne 0 ] && ! dice ALERTA; c=$?; quita_piezas piezas
real z-1 "${E[@]}" "${BASE[@]}"; d=$RC; real z-2 "${E[@]}" "${ARCH[@]}"; e=$RC; real z-3 "${E[@]}" "${LIMP[@]}"; [ "$a$c$d$e$RC" = 00000 ] && [ "${b% *}" -gt 50 ] && [ "${b#* }" -gt 10 ]; si $? "${b% *} listas y ${b#* } pedazos sueltos de los bultos, y 90 mas grandes ($(du -sm "$W/piezas" | cut -f1) MB): a la vista, los trabajos en rojo suelto; escondidos, en verde (LIMITE conocido)"
HL="$(sed -n 's/.*hora buena para un rescate: //p' "$W/reg/z-3.log")"; E+=(RUNNER_TEMP="$W/chico" HOME="$W/casa"); sleep 1.1
a=0; m=0; for x in "$H0" "$HV" "$HL" "${i:0:8}"; do disco 60m; pico "z-r${x//:/}" "${E[@]}" "$S/rescatar-escondidos.sh" "$x" "$W/chico/r"; [ $RC -eq 0 ] && dice '(entero y completo|viene entera)' && [ "$PICO" -lt $TOPE ] || { a=1; echo "        con $x: $PICO KB; $(grep -a FALLA "$W/reg/$N.log" | cut -c1-200)"; }
  [ "$PICO" -le "$m" ] || m=$PICO; [ "$x" != "$H0" ] || diff -r "$W/z-limpio/snapshots" "$W/chico/r/snapshots" >/dev/null || { a=2; echo "        no trae las mismas copias"; }; done; [ $a = 0 ]; si $? "los rescates con la hora de antes, la de en medio, la de despues y por numero, en un disco de 60 MB: enteros, y nunca ocupan mas de $m KB"; disco
# Y si algo firmado pareciera un archivo entero y no lo fuera (nadie sin la contraseña puede hacerlo): se aparta y se sigue.
python3 "$W/firmar.py" "$W/maestra.json" "$W/raras" 1 0 '{"time":5}' && python3 "$W/firmar.py" "$W/maestra.json" "$W/raras" 2 40 '{"time"' && python3 "$W/firmar.py" "$W/maestra.json" "$W/raras" 1 40 '\x02\x28\xb5\x2f\xfd'; a=$?
en "$PM" piezas; for c in snapshots index; do ladron cp --quiet --recursive "$W/raras/" "l/piezas/$c/" >/dev/null 2>&1; for n in "$W/raras"/*; do ladron rm --quiet "l/piezas/$c/${n##*/}" >/dev/null 2>&1; done; done; sleep 1.1
[ $a = 0 ] && rescates piezas "$(date -u +%FT%TZ)" "${i:0:8}"; si $? "cuatro cosas firmadas que no se abren, con nombre de copia y de indice: los dos rescates, enteros"

echo "== dos copias escondidas durante la limpieza, y la mas nueva dice que la anterior es la otra"
# La primera (P) se esconde mientras se guarda la segunda, y la segunda mientras se guarda la tercera (X), que así viene de P. La
# limpieza solo ve la segunda: su lista no nombra a P, y X es más nueva que ella. El ladrón puede hacerlo cada semana.
desde_sano trio; pone() { ladron pipe --quiet "l/trio/snapshots/$1" < "$W/trio-$1" >/dev/null 2>&1; }; tapa_() { ladron cat "l/trio/snapshots/$1" > "$W/trio-$1" 2>/dev/null; ladron rm --quiet "l/trio/snapshots/$1" >/dev/null 2>&1; }
corre t-1 $((HOY + 6 * H)) "${E[@]}" "${BASE[@]}"; a=$RC; P="$(ultimas 1)"; tapa_ "$P"; corre t-2 $((HOY + 12 * H)) "${E[@]}" "${BASE[@]}"; b=$RC; u="$(ultimas 1)"; pone "$P"; tapa_ "$u"
corre t-3 $((HOY + 18 * H)) "${E[@]}" "${BASE[@]}"; c=$RC; X="$(ultimas 1)"; pone "$u"; tapa_ "$P"; tapa_ "$X"; corre t-4 $((HOY + 20 * H)) "${E[@]}" "${LIMP[@]}"; [ "$a$b$c$RC" = 0000 ]; si $? "los cuatro trabajos, en verde (LIMITE conocido: dos copias sueltas)"
real t-5 "${E[@]}" "$S/rescatar-escondidos.sh" "$(sed -n 's/.*hora buena para un rescate: //p' "$W/reg/t-4.log")" "$W/t-5"; [ $RC -eq 0 ] && dice 'entero y completo' && [ -e "$W/t-5/snapshots/$P" ] && [ -e "$W/t-5/snapshots/$X" ]; si $? "y el rescate con la hora buena de esa limpieza sale entero, y trae las dos"

echo "== lo que no se deja bajar, y los nombres con espacios"
desde_sano nobaja; HL="$(date -u +%FT%TZ)"; v="$(ultimas 1)"; sleep 1.1; real y-1 "${E[@]}" "${BASE[@]}"; i="$(ultimas 1)"; sleep 1.1; H1="$(date -u +%FT%TZ)"
de_paso() { python3 -I "$AQUI/s3-de-paso.py" $((PM + 4)) "$PM" falla "$1" >/dev/null 2>"$W/falla.log" & t=$!; sleep 1; en $((PM + 4)) nobaja; }
de_paso "$i"; real y-2 "${E[@]}" "$S/rescatar-escondidos.sh" "$H1" "$W/y-2"; [ $RC -eq 1 ] && dice "FALLA: lo rescatado esta entero, pero 1 archivos no se dejaron bajar y pueden ser copias de las mas nuevas .numeros: ${i:0:8}.*repite con la misma hora; si sale igual tres veces, sirve asi" && ! dice 'entero y completo'; a=$?
RESTIC_REPOSITORY="$W/y-2" rs check --read-data >/dev/null 2>&1 && RESTIC_REPOSITORY="$W/y-2" rs snapshots --json | jq -e --arg v "$v" 'any(.id == $v)' >/dev/null; b=$?; kill $t; wait $t 2>/dev/null; [ "$a$b" = 00 ]; si $? "la copia mas nueva no se deja bajar nunca: no dice \"completo\", dice cual falta, y lo que trajo esta entero"
de_paso "$v"; real y-3 "${E[@]}" "$S/rescatar-escondidos.sh" "$H1" "$W/y-3"; kill $t; wait $t 2>/dev/null; [ $RC -eq 1 ] && dice 'FALLA: lo rescatado esta INCOMPLETO: faltan al menos 1 copias.*algun archivo no se dejo bajar'; si $? "si es una de la lista de la limpieza: INCOMPLETO, y dice que no se dejo bajar"
en "$PM" nobaja; e="$W/mi disco (1)"; mkdir "$e"
# shellcheck disable=SC2086  # sin comillas a proposito
real y-4 "${E[@]}" "$S/rescatar-escondidos.sh" "$H1" $e/r; [ $RC -eq 1 ] && dice 'FALLA: la carpeta lleva espacios en el nombre y va entre comillas. Asi: '; a=$?; o="$(sed -n 's/.*comillas\. Asi: //p' "$W/reg/y-4.log" | head -n 1)"
real y-5 "${E[@]}" bash -c "cd '$W/repo' && $o"; b=$RC; dice "entero y completo en " && [ -e "$e/r/config" ] || b=9; real y-6 "${E[@]}" bash -c "cd '$W/repo' && $o"; [ $RC -eq 1 ] && dice 'ya existe la carpeta'; c=$?; o="$(sed -n 's/.*Borrala primero: //p' "$W/reg/y-6.log" | head -n 1)"; bash -c "$o"; [ "$a$b$c" = 000 ] && [ ! -e "$e/r" ] && [ -d "$e" ]; si $? "un disco con espacios en el nombre: sin comillas lo dice, y las ordenes que da, pegadas tal cual, funcionan"
real y-7 "${E[@]}" BAJAR_EN="$e/copia" "$S/bajar-copia.sh" archivos; a=$RC; o="$(sed -n 's/.*Cuando termines, borrala: //p' "$W/reg/y-7.log")"; [ -s "$e/copia-archivos/fijo.bin" ] || a=9; bash -c "$o"; [ $a = 0 ] && [ ! -e "$e/copia-archivos" ]; si $? "y al bajar una sola copia, igual"
grep -qE 'rescatar-escondidos.sh [0-9TZ:-]+ "/media' "$G" && grep -qF 'BAJAR_EN="/media' "$G" && grep -qF 'rclone copy "' "$G" && grep -qF '| `uso: ' "$G"; si $? "la guia pone las comillas en los ejemplos del disco externo"

echo "== la carrera contra las casillas: esconder, enseñar mientras se mira debajo y esconder otra vez"
quitar() { printf 'MC_CONFIG_DIR="%s" "%s" rm --quiet --recursive --force %s >/dev/null 2>&1' "$W/mcl" "$HERR/mc" "$1"; }
poner() { printf 'MC_CONFIG_DIR="%s" "%s" mirror --quiet --overwrite "%s" "%s" >/dev/null 2>&1' "$W/mcl" "$HERR/mc" "$1" "$2"; }
una_vez() { printf '#!/usr/bin/env bash\n[[ " $* " != *" %s "* ]] || [ -e "%s" ] || { : > "%s"; %s; }\nexec "%s" "$@"\n' "$2" "$W/ya-$1-$2" "$W/ya-$1-$2" "$3" "$(type -P "$1")" > "$W/falso/$1"; chmod +x "$W/falso/$1"; rm -f "$W/ya-$1-$2"; }   # una_vez PROGRAMA ORDEN LO_QUE_PASA_ANTES
# El hueco fabricado de antes: "falso" sigue con sus ocho copias escondidas y con la ALERTA ya dada.
en "$PM" falso; mkdir "$W/ocho"; ladron ls --versions --json --recursive l/falso/snapshots/ 2>/dev/null | jq -rs --argjson d "$HOY_FALSO" 'group_by(.key)[] | sort_by(.lastModified) | select(length > 1 and .[-1].isDeleteMarker == true and (.[0].lastModified[0:19] + "Z" | fromdate) >= $d) | "\(.[0].key | split("/")[-1]) \(.[0].versionId)"' > "$W/ocho.txt"
while read -r n v; do ladron cat --version-id "$v" "l/falso/snapshots/$n" > "$W/ocho/$n" 2>/dev/null; done < "$W/ocho.txt"; x="$(quitar "$(awk '{printf " \"l/falso/snapshots/%s\"", $1}' "$W/ocho.txt")")"
una_vez python3 escondido "$(poner "$W/ocho" l/falso/snapshots)"; una_vez restic forget "$x"
corre e-1 $((HOY_FALSO + 54 * H + 900)) "${E[@]}" PRIMERA_LIMPIEZA=si "${LIMP[@]}"; rm "$W/falso/python3" "$W/falso/restic"; [ -e "$W/ya-python3-escondido" ] && [ "$(wc -l < "$W/ocho.txt")" = 8 ] && alerta '.*la casilla no sirve \(debajo, en el bucket, hay 8 copias' && ! dice 'se acepto'; si $? "ocho copias escondidas cuando el 3 lee la lista, a la vista (identicas) cuando mira debajo y escondidas otra vez: la casilla no acepta el hueco"
# Un almacen joven entero, con las casillas de la primera vez.
bucket_nuevo recien; en "$PM" recien; real e-2 "${E[@]}" CREAR_ALMACEN=si "${BASE[@]}"; a=$RC; real e-3 "${E[@]}" PRIMERA_VEZ=si "${ARCH[@]}"; real e-4 "${E[@]}" "${BASE[@]}"; [ "$a$RC" = 00 ] || echo "  MAL   el almacen joven"
ladron mirror --quiet l/recien "$W/recien" >/dev/null 2>&1; x="$(quitar 'l/recien/snapshots')"; eval "$x"
una_vez python3 escondido "$(poner "$W/recien/snapshots" l/recien/snapshots)"; una_vez restic backup "$x"
real e-5 "${E[@]}" PATH="$W/falso:$PATH" PRIMERA_VEZ=si "${BASE[@]}"; [ -e "$W/ya-python3-escondido" ] && alerta "no habia ninguna copia anterior de 'base'" && dice "la casilla 'primera vez' no cuenta: debajo, en el bucket, hay 3 copias"; si $? "lo mismo con todas las copias de un almacen joven y la casilla 'primera vez' del 1: no cuenta, y avisa"
eval "$x"; ladron rm --quiet l/recien/config >/dev/null 2>&1; x="$x; $(quitar l/recien/config)"
una_vez python3 escondido "$(poner "$W/recien" l/recien)"; una_vez restic init "$x"
real e-6 "${E[@]}" PATH="$W/falso:$PATH" CREAR_ALMACEN=si "${BASE[@]}"; rm "$W/falso/python3" "$W/falso/restic"; [ -e "$W/ya-python3-escondido" ] && [ $RC -ne 0 ] && dice 'debajo hay uno escondido' && [ ! -e "$W/ya-restic-init" ]; si $? "y con el config tambien escondido: no se crea otro almacen encima"
# Ensuciar lo que sirve para probar que lo de debajo se ve: las ultimas versiones del archivo de prueba, y los ultimos candados.
bucket_nuevo sucio; en "$PM" sucio; real e-7 "${E[@]}" CREAR_ALMACEN=si "${BASE[@]}"; a=$RC
for n in 1 2 3 4 5; do printf 'mala%s' $n | ladron pipe --quiet l/sucio/prueba-de-borrado.txt >/dev/null 2>&1; ladron rm --quiet l/sucio/prueba-de-borrado.txt >/dev/null 2>&1; done
for n in $(seq 12); do n="locks/$(echo "$n" | sha256sum | cut -c1-64)"; echo basura | ladron pipe --quiet "l/sucio/$n" >/dev/null 2>&1; ladron rm --quiet "l/sucio/$n" >/dev/null 2>&1; done
real e-8 "${E[@]}" bash -c 'source "$1/comun.sh"; empezar x; SOLO_MIRAR=si usar_restic; bucket; probar_debajo; cat "$TRABAJO/con.txt"' _ "$S"; [ "$a$RC" = 00 ] && dice 'el archivo de prueba escondido'; si $? "ensuciar las ultimas versiones del archivo de prueba y los ultimos candados: se prueba con las mas viejas, y no sale un NO SIGAS falso"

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
corre v-0 $((t0 + 60)) env CREAR_ALMACEN=si "${BASE[@]}"; sin_trampa; [ $RC -ne 0 ] && ! dice ALERTA && dice 'en el bucket no hay nada escondido ni tapado: es el estreno'; a=$?; corre v-0b $((t0 + 90)) env CREAR_ALMACEN=si "${BASE[@]}"; [ "$a$RC" = 00 ]; si $? "la primera de todas con un corte de internet: rojo suelto, y otra vez con su casilla sale verde"; export RESTIC_REPOSITORY="$W/vida"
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
      28-6) corre v-b28 $b "${BASE[@]}"; prevista v-b28 "no hay copias de base entre el [0-9T:-]* y el [0-9T:-]* UTC .[0-9]* horas; toca una cada 6.\\. "
            # El dueño lo atiende como dice la guia: mira Actions y corre el 3 con su casilla. Un dia entero cabe en lo que se perdona: no hay nada que aceptar.
            corre v-casilla $((b + 600)) env PRIMERA_LIMPIEZA=si "${LIMP[@]}"; mira v-casilla; dice 'la casilla estaba marcada y no hizo falta' || { falsas=$((falsas + 1)); echo "  MAL: la casilla tras el dia sin GitHub"; } ;;
      *) corre "v-b$d-$h" $b "${BASE[@]}"; mira "v-b$d-$h" ;;
    esac
    [ "$d-$h" != 20-12 ] || { corre v-rep $((b + 900)) "${BASE[@]}"; mira v-rep; corre v-rep2 $((b + 1200)) "${ARCH[@]}"; mira v-rep2; }   # a mano, otra vez
    if [ $h = 6 ]; then a=$((t + 7 * H + 2820 + (d * 11) % 50 * 60)); case $d in
      5|15|16) ;;                                                         # un dia suelto, y dos seguidos, sin los archivos
      17) corre v-a17 $a "${ARCH[@]}"; prevista v-a17 "no hay copias de archivos entre el [0-9T:-]* y el [0-9T:-]* UTC .[0-9]* horas; toca una cada 24.\\. " ;;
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
[ $previstas = $((d > 28 ? 2 : d > 17 ? 1 : 0)) ]; si $? "y $previstas ALERTAS previstas, una sola vez cada una: un dia entero sin la base, dos seguidos sin los archivos (el aviso da las dos fechas y la guia dice como saber si fue eso)"
[ $rojos = $((d > 33 ? 1 : 0)) ]; si $? "un fallo de internet: un rojo suelto sin ALERTA, y nada despues"
corre v-ver "$hoy" "$S/ver-copias.sh"; grep -q "La mas vieja: base $(date -u -d "@$d0" +%F) .*archivos $(date -u -d "@$d0" +%F) " "$W/reg/v-ver.log"; si $? "la mas vieja sigue siendo la del primer dia"
fi
! grep -rhaE 'ALERTA|FALLA' "$W/reg" | grep -vE 'la casilla no sirve' | grep -qiE 'casilla|marcando|es solo eso|solo te falto'; si $? "en todos los registros de esta prueba, ningun aviso invita a marcar una casilla"
[ -z "$(ls -A "$W/tmp"; find "$W" -maxdepth 2 -name '*.trabajo')" ]; si $? "no queda ninguna carpeta de trabajo sin borrar"
echo; echo "ATAQUES: $bien bien, $mal mal"; [ "$mal" -eq 0 ]
