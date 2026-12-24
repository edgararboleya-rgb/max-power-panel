#!/usr/bin/env bash
# =====================================================================
# instalar.sh [cliente] [servidor] — pone restic, rclone y Postgres 17 en
# el equipo de GitHub (Ubuntu 24.04), comprobando lo que instala:
#   restic y rclone: versión fija; su huella SHA-256 está escrita aquí;
#   Postgres: el repositorio oficial (apt.postgresql.org), con la llave que
#     trae el propio Ubuntu y cuya huella también se comprueba. apt rechaza
#     cualquier paquete que no esté firmado con ella.
# =====================================================================
set -euo pipefail
RESTIC=0.20.0
RESTIC_SHA=0ccd9fa7885074a24603b051e01bf9bd8b5e45d6a1791e9d9887e9e9372107f7
RCLONE=1.76.1
RCLONE_SHA=76e009a1d5d9325eeec3f9e0f6140c48f7b06a8cc66cec4d8ce8f1024ffa6c31
PGDG_LLAVE=B97B0AFCAA1A47F044F244A07FCC7D46ACCC4CF8

DEST="${INSTALAR_EN:-/usr/local/bin}"
SUDO=(sudo); [ "$(id -u)" -ne 0 ] || SUDO=()
t="$(mktemp -d)"; trap 'rm -rf "$t"' EXIT

bajar() { # URL HUELLA ARCHIVO
  curl -fsSL --proto '=https' --retry 5 --retry-all-errors -m 300 -o "$3" "$1"
  printf '%s  %s\n' "$2" "$3" | sha256sum -c --quiet - \
    || { echo "FALLA: lo descargado no es lo que se esperaba; no se instala" >&2; exit 1; }
}
bajar "https://github.com/restic/restic/releases/download/v$RESTIC/restic_${RESTIC}_linux_amd64.bz2" "$RESTIC_SHA" "$t/restic.bz2"
bunzip2 "$t/restic.bz2"
bajar "https://github.com/rclone/rclone/releases/download/v$RCLONE/rclone-v$RCLONE-linux-amd64.zip" "$RCLONE_SHA" "$t/rclone.zip"
unzip -q -j "$t/rclone.zip" "rclone-v$RCLONE-linux-amd64/rclone" -d "$t"
"${SUDO[@]}" install -m 755 "$t/restic" "$t/rclone" "$DEST/"
"$DEST/restic" version | cut -d' ' -f1-2
"$DEST/rclone" version | sed 1q
python3 --version || { echo "FALLA: en este equipo falta python3; sin el no se puede mirar lo escondido en Backblaze" >&2; exit 1; }   # viene con Ubuntu

paquetes=()
for x in "$@"; do
  case "$x" in
    cliente)  paquetes+=(postgresql-client-17) ;;
    servidor) paquetes+=(postgresql-17) ;;
    *) echo "FALLA: no conozco '$x'" >&2; exit 1 ;;
  esac
done
[ "${#paquetes[@]}" -gt 0 ] || exit 0
export DEBIAN_FRONTEND=noninteractive
apt_() { "${SUDO[@]}" apt-get -o Acquire::Retries=5 -qq "$@" >"$t/apt.txt" 2>&1 || { tail -n 5 "$t/apt.txt" >&2; exit 1; }; }
apt_ update
apt_ install -y postgresql-common
llave=/usr/share/postgresql-common/pgdg/apt.postgresql.org.asc
huellas="$(GNUPGHOME="$t" gpg --batch --with-colons --show-keys "$llave" 2>/dev/null | awk -F: '$1=="pub"{p=1} $1=="fpr"&&p{print $10; p=0}')"
[ "$huellas" = "$PGDG_LLAVE" ] || { echo "FALLA: la llave de PostgreSQL no es la esperada" >&2; exit 1; }
echo "deb [signed-by=$llave] https://apt.postgresql.org/pub/repos/apt noble-pgdg main" \
  | "${SUDO[@]}" tee /etc/apt/sources.list.d/pgdg.list >/dev/null
apt_ update
apt_ install -y "${paquetes[@]}"
[ -z "${GITHUB_PATH:-}" ] || echo /usr/lib/postgresql/17/bin >> "$GITHUB_PATH"
/usr/lib/postgresql/17/bin/pg_dump --version
