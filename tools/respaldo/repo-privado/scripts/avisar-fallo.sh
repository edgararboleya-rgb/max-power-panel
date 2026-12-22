#!/usr/bin/env bash
# avisar-fallo.sh — si algo falló antes de llegar al script (por ejemplo, al
# instalar), igual se avisa a healthchecks.io.
source "$(dirname "${BASH_SOURCE[0]}")/comun.sh"
avisar /fail
