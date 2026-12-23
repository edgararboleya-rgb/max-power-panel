#!/usr/bin/env bash
# =====================================================================
# crear-bucket-b2.sh — se corre UNA vez, a mano (en un Codespace). Pide la
# llave maestra de Backblaze (no se ve ni se guarda) y con ella:
#   1. crea el bucket: privado, con cerrojo (Object Lock) de 30 días y con
#      la regla "lo escondido se borra a los 400 días" (más de los 12 meses
#      que se guarda una copia);
#   2. crea la llave del respaldo: lee y agrega, pero NO puede borrar de
#      verdad, ni quitar el cerrojo, ni cambiar el bucket, ni crear llaves;
#   3. lo comprueba: sube un archivito e intenta borrarlo con esa llave.
#      Tiene que decirle que no.
# La página web de Backblaze no sirve para el paso 2: sus llaves de "leer y
# escribir" siempre pueden borrar.
# =====================================================================
set -euo pipefail
API="${B2_API:-https://api.backblazeb2.com}"
falla() { printf 'FALLA: %s\n' "$*" >&2; exit 1; }
if [ -t 0 ]; then echo "La llave maestra no se va a ver mientras la pegas."; fi
read -rsp "keyID de la llave maestra: " mid; echo
read -rsp "applicationKey de la llave maestra: " mclave; echo
mid="${mid//[[:space:]]/}"; mclave="${mclave//[[:space:]]/}"

entrar() { # ID CLAVE
  printf 'user = "%s:%s"\n' "$1" "$2" | curl -sS -m 30 --config - "$API/b2api/v4/b2_authorize_account"
}
pedir() { # FICHA URL CUERPO
  printf 'header = "Authorization: %s"\n' "$1" | curl -sS -m 30 --config - -X POST -H 'Content-Type: application/json' --data "$3" "$2"
}
bien() { jq -e 'has("status") | not' >/dev/null 2>&1 <<<"$1" || falla "$2: $(jq -r '.code // "sin respuesta"' <<<"$1" 2>/dev/null)"; }

a="$(entrar "$mid" "$mclave")"; bien "$a" "Backblaze no acepto la llave maestra"
unset mclave
ficha="$(jq -r .authorizationToken <<<"$a")"; cuenta="$(jq -r .accountId <<<"$a")"
url="$(jq -r .apiInfo.storageApi.apiUrl <<<"$a")"; s3="$(jq -r .apiInfo.storageApi.s3ApiUrl <<<"$a")"

nombre="respaldo-$(od -An -N8 -tx1 /dev/urandom | tr -d ' \n')"
b="$(pedir "$ficha" "$url/b2api/v4/b2_create_bucket" "$(jq -n --arg c "$cuenta" --arg n "$nombre" '{
  accountId: $c, bucketName: $n, bucketType: "allPrivate", fileLockEnabled: true,
  defaultServerSideEncryption: {mode: "SSE-B2", algorithm: "AES256"},
  lifecycleRules: [{fileNamePrefix: "", daysFromUploadingToHiding: null, daysFromHidingToDeleting: 400}]}')")"
bien "$b" "no se pudo crear el bucket"
bid="$(jq -r .bucketId <<<"$b")"
b="$(pedir "$ficha" "$url/b2api/v4/b2_update_bucket" "$(jq -n --arg c "$cuenta" --arg b "$bid" '{
  accountId: $c, bucketId: $b, defaultRetention: {mode: "compliance", period: {duration: 30, unit: "days"}}}')")"
bien "$b" "no se pudo poner el cerrojo de 30 dias"
jq -e '.fileLockConfiguration.value | .isFileLockEnabled and .defaultRetention.mode == "compliance" and .defaultRetention.period.duration == 30' \
  >/dev/null <<<"$b" || falla "el cerrojo no quedo puesto"
jq -e '.lifecycleRules | length == 1 and .[0].daysFromHidingToDeleting == 400 and .[0].daysFromUploadingToHiding == null' \
  >/dev/null <<<"$b" || falla "la regla de 400 dias no quedo puesta"
echo "1. Bucket creado, con cerrojo de 30 dias y regla de 400 dias."

k="$(pedir "$ficha" "$url/b2api/v4/b2_create_key" "$(jq -n --arg c "$cuenta" --arg b "$bid" '{
  accountId: $c, keyName: "respaldo-sin-borrar", bucketIds: [$b],
  capabilities: ["listAllBucketNames", "listBuckets", "readBuckets", "listFiles", "readFiles", "writeFiles"]}')")"
bien "$k" "no se pudo crear la llave"
kid="$(jq -r .applicationKeyId <<<"$k")"; kclave="$(jq -r .applicationKey <<<"$k")"
echo "2. Llave del respaldo creada."

a="$(entrar "$kid" "$kclave")"; bien "$a" "la llave nueva no entra"
f2="$(jq -r .authorizationToken <<<"$a")"
u="$(pedir "$f2" "$url/b2api/v4/b2_get_upload_url" "{\"bucketId\":\"$bid\"}")"; bien "$u" "la llave nueva no puede subir"
sha="$(printf prueba | sha1sum | cut -d' ' -f1)"
r="$(printf 'header = "Authorization: %s"\n' "$(jq -r .authorizationToken <<<"$u")" \
  | curl -sS -m 30 --config - -X POST -H 'X-Bz-File-Name: prueba-de-borrado.txt' -H 'Content-Type: text/plain' \
    -H "X-Bz-Content-Sha1: $sha" --data-binary prueba "$(jq -r .uploadUrl <<<"$u")")"
bien "$r" "la llave nueva no pudo subir el archivo de prueba"
borrar="$(jq -c '{fileName, fileId}' <<<"$r")"
r="$(pedir "$f2" "$url/b2api/v4/b2_delete_file_version" "$borrar")"
jq -e '.status == 401 or .status == 403' >/dev/null 2>&1 <<<"$r" || falla "la llave del respaldo PUDO borrar. No la uses."
r="$(pedir "$f2" "$url/b2api/v4/b2_hide_file" "{\"bucketId\":\"$bid\",\"fileName\":\"prueba-de-borrado.txt\"}")"
bien "$r" "la llave nueva no puede esconder archivos (restic lo necesita para limpiar)"
r="$(pedir "$ficha" "$url/b2api/v4/b2_delete_file_version" "$borrar")"
jq -e '.status == 401 or .status == 403' >/dev/null 2>&1 <<<"$r" || falla "el cerrojo no funciona: la llave maestra pudo borrar."
echo "3. Comprobado: ni la llave del respaldo ni la maestra pueden borrar una copia recien subida."
printf '\nCopia estos cuatro valores a los secretos del repositorio privado:\n\n'
printf '  B2_PUNTO           %s\n  B2_BUCKET          %s\n  B2_LLAVE_ID        %s\n  B2_LLAVE_SECRETA   %s\n\n' \
  "${s3#https://}" "$nombre" "$kid" "$kclave"
echo "La ultima no se vuelve a enseñar. Cuando los tengas guardados, escribe: clear"
