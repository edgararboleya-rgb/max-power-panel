#!/usr/bin/env bash
# revisar-llave-b2.sh — comprueba que la llave de B2 que usa el respaldo NO
# pueda borrar copias de verdad ni cambiar el bucket. Si puede, falla.
source "$(dirname "${BASH_SOURCE[0]}")/comun.sh"
exige B2_LLAVE_ID B2_LLAVE_SECRETA B2_BUCKET
r="$(printf 'user = "%s:%s"\n' "$B2_LLAVE_ID" "$B2_LLAVE_SECRETA" \
  | curl -sS -m 30 --retry 4 --retry-all-errors --config - \
    "${B2_API:-https://api.backblazeb2.com}/b2api/v4/b2_authorize_account" 2>/dev/null)" \
  || falla "no se pudo preguntar a Backblaze que puede hacer la llave"
puede="$(jq -r '.apiInfo.storageApi.allowed.capabilities[]?' <<<"$r" 2>/dev/null || true)"
[ -n "$puede" ] || falla "Backblaze no acepto la llave de B2"
de_mas="$(grep -vxE 'listAllBucketNames|listBuckets|readBuckets|listFiles|readFiles|writeFiles' <<<"$puede" | paste -sd' ' || true)"
[ -z "$de_mas" ] || falla "la llave de B2 puede hacer de mas ($de_mas). Con ella un ladron podria destruir las copias. Haz otra con crear-bucket-b2.sh."
n="$(jq -r --arg b "$B2_BUCKET" '.apiInfo.storageApi.allowed.buckets | if type=="array" and length==1 and .[0].name==$b then "si" else "no" end' <<<"$r")"
[ "$n" = si ] || falla "la llave de B2 no esta limitada a este unico bucket"
paso "la llave de B2 no puede borrar copias (bien)"
