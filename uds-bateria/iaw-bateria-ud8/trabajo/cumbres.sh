#!/usr/bin/env bash
# cumbres.sh — Administra la web del club desde la terminal, con WP-CLI. Se lanza en el contenedor «admin»:
#   ./bateria.sh cumbres informe | salidas | usuarios | exportar | copia | restaurar [carpeta] | actualizar
set -euo pipefail
WEB=/var/www/cumbres         # dónde está WordPress
DATOS=/trabajo               # dónde se guardan copias y exportaciones: FUERA de la carpeta de la web
wp() { command wp --path="$WEB" "$@"; }
fecha=$(date +%F-%H%M%S)

case "${1:-}" in

informe)                     # 👀 1.1 · cómo está la web, de un vistazo
    echo "Web:      $(wp option get home) · WordPress $(wp core version)"
    echo "Entradas: $(wp post list --post_type=post --post_status=publish --format=count) publicadas"
    echo "Plugins:  $(wp plugin list --status=active --format=count) activos · $(wp plugin list --status=inactive --format=count) sin activar"
    ;;

salidas)                     # ✍️ 1.2 · SOLO un número: las entradas publicadas (lo usará otro script)
    wp post list --post_type=post --post_status=publish --format=count
    ;;

usuarios)                    # ✍️ 1.3 · CSV con dos columnas, user_login y roles (para abrirlo en una hoja de cálculo)
    wp user list --fields=user_login,roles --format=csv
    ;;

exportar)                    # ✍️ 4.3 y 4.4 · en $DATOS/exportar/: cumbres.xml (WXR de las entradas) y salidas.csv
    # salidas.csv: ID, post_date y post_title de cada entrada publicada
    destino="$DATOS/exportar"
    mkdir -p "$destino"
    temporal=$(mktemp -d "$destino/.exportando.XXXXXX")
    trap 'rm -rf -- "$temporal"' EXIT
    wp export --dir="$temporal" --post_type=post --max_file_size=-1 --filename_format=cumbres.xml
    test -s "$temporal/cumbres.xml"
    wp post list --post_type=post --post_status=publish --fields=ID,post_date,post_title --format=csv > "$temporal/salidas.csv"
    mv -f -- "$temporal/cumbres.xml" "$temporal/salidas.csv" "$destino/"
    ;;

copia)                       # ✍️ 6.1 · en $DATOS/copias/<fecha>/: cumbres.sql (la base) y wp-content.tar.gz
    mkdir -p "$DATOS/copias"
    temporal=$(mktemp -d "$DATOS/copias/.copiando.XXXXXX")
    trap 'rm -rf -- "$temporal"' EXIT
    wp db export "$temporal/cumbres.sql"
    tar -czf "$temporal/wp-content.tar.gz" -C "$WEB" wp-content
    destino="$DATOS/copias/$fecha-${temporal##*.}"
    mv -- "$temporal" "$destino"
    printf 'Copia guardada en %s\n' "$destino"
    ;;

restaurar)                   # ✍️ 6.2 y 6.3 · la copia que se diga ($2) o la última; ANTES, comprobar que está entera
    origen=${2:-}
    if [[ -z "$origen" ]]; then
        shopt -s nullglob
        copias=("$DATOS"/copias/*/)
        if (( ${#copias[@]} )); then origen=${copias[-1]}; fi
    elif [[ "$origen" != /* ]]; then
        origen="$DATOS/copias/$origen"
    fi
    if [[ -z "$origen" || ! -s "$origen/cumbres.sql" || ! -s "$origen/wp-content.tar.gz" ]]; then
        echo 'No existe una copia completa para restaurar' >&2
        exit 1
    fi
    temporal=$(mktemp -d "$WEB/.restaurando.XXXXXX")
    trap 'rm -rf -- "$temporal"' EXIT
    tar -xzf "$origen/wp-content.tar.gz" -C "$temporal"
    [[ -d "$temporal/wp-content/plugins" && -d "$temporal/wp-content/themes" ]] || {
        echo 'La copia de wp-content no contiene plugins y temas' >&2
        exit 1
    }
    wp db export "$temporal/antes.sql"
    if ! wp db import "$origen/cumbres.sql"; then
        wp db import "$temporal/antes.sql"
        exit 1
    fi
    if ! mv -- "$WEB/wp-content" "$temporal/anterior"; then
        wp db import "$temporal/antes.sql"
        exit 1
    fi
    if ! mv -- "$temporal/wp-content" "$WEB/wp-content"; then
        mv -- "$temporal/anterior" "$WEB/wp-content"
        wp db import "$temporal/antes.sql"
        exit 1
    fi
    printf 'Restaurada la copia %s\n' "$origen"
    ;;

actualizar)                  # ✍️ 6.4 · primero una copia; después plugins y temas al día
    "$0" copia
    wp plugin update --all
    wp theme update --all
    ;;

*)
    echo "Uso: $0 informe | salidas | usuarios | exportar | copia | restaurar [carpeta] | actualizar" >&2; exit 1 ;;
esac
