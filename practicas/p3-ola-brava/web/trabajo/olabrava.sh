#!/usr/bin/env bash
# olabrava.sh — Administra la web de Ola Brava desde la terminal, con WP-CLI. Se lanza en el contenedor «admin»:
#   docker compose exec admin bash /trabajo/olabrava.sh informe | exportar | copia | restaurar [carpeta]
set -euo pipefail
WEB=/var/www/html            # dónde está WordPress
COPIAS=/copias               # las copias de seguridad (la carpeta copias/ de web/, que sí va a Git)
GUARDAR=2                    # copias que se conservan
wp() { command wp --path="$WEB" "$@"; }
fecha=$(date +%F-%H%M%S)

case "${1:-}" in

informe)                     # 👀 resuelto: cómo está la web, de un vistazo
    echo "Web:      $(wp option get home) · WordPress $(wp core version)"
    echo "Entradas: $(wp post list --post_type=post --post_status=publish --format=count) publicadas"
    echo "Usuarios:"; wp user list --fields=user_login,roles --format=table
    ;;

exportar)                    # ✍️ A4 · las noticias en dos formatos: WXR (para otro WordPress) y CSV (para una hoja de cálculo)
    echo "✘ exportar: sin hacer" >&2; exit 1
    ;;

copia)                       # ✍️ A4 · la base de datos + wp-content, en una carpeta con la fecha; se guardan las 2 últimas
    echo "✘ copia: sin hacer" >&2; exit 1
    ;;

restaurar)                   # 👀 resuelto: la copia que se diga, o la última; antes, comprobar que está entera
    ls -d "$COPIAS"/*/ >/dev/null 2>&1 || { echo "✘ No hay ninguna copia en $COPIAS" >&2; exit 1; }
    origen="${2:-$(ls -1d "$COPIAS"/*/ | tail -n 1)}"
    origen="${origen%/}"
    [ -s "$origen/olabrava.sql" ] && [ -s "$origen/wp-content.tar.gz" ] || { echo "✘ Copia incompleta: $origen" >&2; exit 1; }
    tar -tzf "$origen/wp-content.tar.gz" >/dev/null
    wp db import "$origen/olabrava.sql"
    rm -rf "$WEB/wp-content.viejo"
    mv "$WEB/wp-content" "$WEB/wp-content.viejo"
    tar -xzf "$origen/wp-content.tar.gz" -C "$WEB" && rm -rf "$WEB/wp-content.viejo"
    wp cache flush
    echo "Restaurada $origen"
    ;;

*)
    echo "Uso: $0 informe | exportar | copia | restaurar [carpeta]" >&2
    exit 1
    ;;
esac
