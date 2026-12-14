#!/usr/bin/env bash
# comprobar.sh — Comprueba el laboratorio de la UD7: la web desde «cliente» (como un visitante), la base de datos desde
# dentro del servidor de MariaDB (como root) y WordPress por dentro con wp-cli desde «admin».
#   bash comprobar.sh
set -u   # sin pipefail: «… | grep -q» corta la tubería al encontrar y daría falsos fallos
cd "$(dirname "$0")"
# Tu usuario para «admin» (wp-cli), para que lo que crea siga siendo tuyo. Con Docker sin root o Docker Desktop, dentro
# del contenedor tú eres root (0:0). Se guarda en .env (docker compose lo lee solo) y, si ha cambiado, se recrea «admin».
if docker info --format '{{.OperatingSystem}} {{.SecurityOptions}}' 2>/dev/null | grep -qE 'Docker Desktop|rootless'; then
    yo=0:0
else
    yo="$(id -u):$(id -g)"
fi
if [ "$(cat .env 2>/dev/null)" != "YO=$yo" ]; then
    echo "YO=$yo" > .env
    [ -n "$(docker compose ps -q admin 2>/dev/null)" ] && docker compose up -d admin >/dev/null 2>&1
fi
# Lo que se quedó a nombre de otro usuario (un kit anterior o un contenedor que ya estaba en marcha) vuelve a ser tuyo:
# PHP lo arregla al arrancar de nuevo y el resto de carpetas, un contenedor de un momento (sin sudo).
devolver() {
    [ -z "$(find www logs ! -user "$(id -u)" -print -quit 2>/dev/null)" ] && return 0
    echo "Hay ficheros a nombre de otro usuario: te los devuelvo…"
    docker compose up -d --force-recreate php admin >/dev/null 2>&1
    for _ in $(seq 1 30); do [ "$(docker compose exec -T php cat /proc/1/comm 2>/dev/null)" = php-fpm ] && break; sleep 1; done
    docker run --rm -v "$PWD":/k alpine:3.20 sh -c 'cd /k && chown -R "$$yo" www logs' 2>/dev/null
    if [ -z "$(find www logs ! -user "$(id -u)" -print -quit 2>/dev/null)" ]; then
        printf '\e[32m✔ Todo es tuyo otra vez\e[0m\n'
    else
        printf '\e[31m✘ Siguen ficheros a nombre de otro\e[0m (%s): avisa al profesor\n' "$(find www logs ! -user "$(id -u)" -print -quit)"
    fi
}
[ -n "$(docker compose ps -q php 2>/dev/null)" ] && devolver
U=https://gaceta.localhost:8450
WIKI=https://wiki.localhost:8450
ROOTPW=raiz-del-lab
ok=0; total=0
web()  { docker compose exec -T cliente curl -sk --max-time 15 "$@" 2>/dev/null; }
code() { web -o /dev/null -w '%{http_code}' "$@"; }
sql()  { docker compose exec -T db mariadb -uroot -p"$ROOTPW" -N -B -e "$1" 2>/dev/null; }
wp()   { docker compose exec -T admin wp "$@" 2>/dev/null; }
php()  { docker compose exec -T php php -r "$1" 2>/dev/null; }
check() {                                                        # check "descripción" "pista" función
    total=$((total+1)); local d=$1 pista=$2; shift 2
    if "$@" >/dev/null 2>&1; then
        ok=$((ok+1)); printf '  \e[32m✔\e[0m %s\n' "$d"
    else
        printf '  \e[31m✘\e[0m %s\n' "$d"
        [ "$primera" = 1 ] && printf '      \e[33m💡 %s\e[0m\n' "$pista" && primera=0   # la pista, solo en la primera que falla
    fi
}
primera=1
docker compose ps --status running -q cliente | grep -q . || { echo "✘ El laboratorio no está arrancado: docker compose up -d"; exit 1; }

base_usuario() {   # la base gaceta y gaceta_app con permisos SOLO en ella (nada global, nada en otras bases)
    [ "$(sql "SHOW DATABASES LIKE 'gaceta'")" = gaceta ] || return 1
    [ "$(sql "SELECT COUNT(*) FROM information_schema.SCHEMA_PRIVILEGES WHERE GRANTEE LIKE '''gaceta_app''@%' AND TABLE_SCHEMA='gaceta'")" -ge 1 ] || return 1
    [ "$(sql "SELECT COUNT(*) FROM information_schema.USER_PRIVILEGES WHERE GRANTEE LIKE '''gaceta_app''@%' AND PRIVILEGE_TYPE<>'USAGE'")" = 0 ] || return 1
    [ "$(sql "SELECT COUNT(*) FROM information_schema.SCHEMA_PRIVILEGES WHERE GRANTEE LIKE '''gaceta_app''@%' AND TABLE_SCHEMA<>'gaceta'")" = 0 ]
}
config() {         # wp-config.php: entra como gaceta_app (no root), claves y sales únicas, prefijo distinto de wp_
    [ -f www/gaceta/wp-config.php ] || return 1
    [ "$(wp config get DB_USER)" = gaceta_app ] || return 1
    ! grep -q "put your unique phrase here\|pon aquí tu frase aleatoria" www/gaceta/wp-config.php || return 1
    [ "$(wp config get AUTH_KEY | wc -c)" -ge 40 ] || return 1
    local p; p=$(wp config get table_prefix); [ -n "$p" ] && [ "$p" != wp_ ]
}
instalado() {      # instalado, con su título y su descripción, y la portada responde por HTTPS con su dirección
    wp core is-installed || return 1
    [ "$(wp option get blogname)" = "La Gaceta del Barrio" ] || return 1
    [ -n "$(wp option get blogdescription)" ] || return 1
    [ "$(wp option get home)" = "$U" ] || return 1
    [ "$(code "$U/")" = 200 ]
}
enlaces() {        # enlaces permanentes con el nombre de la entrada, y Nginx los lleva a WordPress
    [ "$(wp option get permalink_structure)" = "/%postname%/" ] || return 1
    [ "$(code "$U/hola-mundo/")" = 200 ]
}
subidas() {        # 10 MB: ni Nginx (413) ni PHP lo cortan
    local up post
    up=$(php '$v=ini_get("upload_max_filesize");$n=(int)$v;$u=strtoupper(substr($v,-1));echo $u=="G"?$n*1024:($u=="M"?$n:intdiv($n,1048576));')
    post=$(php '$v=ini_get("post_max_size");$n=(int)$v;$u=strtoupper(substr($v,-1));echo $u=="G"?$n*1024:($u=="M"?$n:intdiv($n,1048576));')
    [ "${up:-0}" -ge 10 ] && [ "${post:-0}" -gt 10 ] || return 1
    docker compose exec -T cliente sh -c '[ -f /tmp/10m ] || head -c 10485760 /dev/zero > /tmp/10m' || return 1
    [ "$(code -F async-upload=@/tmp/10m "$U/wp-admin/async-upload.php")" != 413 ]
}
usuarios() {       # un solo administrador (y no se llama admin) y «redaccion» con el rol de editor
    [ "$(wp user list --role=administrator --format=count)" = 1 ] || return 1
    ! wp user get admin || return 1
    [ "$(wp user get redaccion --field=roles)" = editor ]
}
editor_off() {     # sin editor de ficheros en el escritorio, y wp-config.php no lo puede escribir cualquiera
    [ "$(wp config get DISALLOW_FILE_EDIT)" = 1 ] || return 1
    local m; m=$(stat -c %a www/gaceta/wp-config.php); [ $(( 8#$m & 8#022 )) = 0 ]
}
xmlrpc() {         # xmlrpc.php cerrado en Nginx
    [ "$(code -X POST -d '<methodCall><methodName>system.listMethods</methodName></methodCall>' "$U/xmlrpc.php")" = 403 ]
}
ficheros() {       # PHP en uploads no se ejecuta; wp-config.php y readme.html no se sirven
    [ -f www/gaceta/wp-config.php ] && [ -f www/gaceta/readme.html ] || return 1   # que existan: si no, el 404 no dice nada
    mkdir -p www/gaceta/wp-content/uploads && echo '<?php echo "SE-EJECUTA";' > www/gaceta/wp-content/uploads/prueba-ud7.php
    local r; r=$(web "$U/wp-content/uploads/prueba-ud7.php"); rm -f www/gaceta/wp-content/uploads/prueba-ud7.php
    ! grep -q SE-EJECUTA <<<"$r" || return 1
    case "$(code "$U/wp-config.php")" in 403|404) ;; *) return 1;; esac
    case "$(code "$U/readme.html")"   in 403|404) ;; *) return 1;; esac
}
wiki() {           # DokuWiki instalada en wiki.localhost, sin install.php y con sus datos fuera de la web
    [ -f www/wiki/conf/local.php ] && [ ! -e www/wiki/install.php ] || return 1
    web "$WIKI/doku.php" | grep -q 'DokuWiki' || return 1
    case "$(code "$WIKI/data/pages/wiki/dokuwiki.txt")" in 403|404) ;; *) return 1;; esac
    case "$(code "$WIKI/conf/users.auth.php")"         in 403|404) ;; *) return 1;; esac
}

echo "Laboratorio UD7 · WordPress: La Gaceta del Barrio"
echo "— Sesión 1 · Instalarlo —"
check "La base gaceta y gaceta_app, con permisos solo en ella" \
      "Apartado 2 de la web: CREATE DATABASE, CREATE USER y GRANT … ON gaceta.*, como root dentro de db." base_usuario
check "wp-config.php: gaceta_app, claves y sales únicas, prefijo ≠ wp_" \
      "Apartado 5: el asistente en https://gaceta.localhost:8450 (servidor db, prefijo gz_). Lo crea él." config
check "WordPress instalado: título, descripción y portada por HTTPS" \
      "Apartados 5 y 6.2: título «La Gaceta del Barrio», instalado desde gaceta.localhost y una Descripción corta en Ajustes › Generales." instalado
echo "— Sesión 2 · Configurarlo y asegurarlo —"
check "Enlaces permanentes /%postname%/: /hola-mundo/ da 200" \
      "Apartado 7: Ajustes › Enlaces permanentes › Nombre de la entrada, y en gaceta.conf el try_files termina en /index.php?\$args." enlaces
check "Se puede subir un fichero de 10 MB (Nginx y PHP de acuerdo)" \
      "Apartado 8: client_max_body_size en gaceta.conf (y nginx -s reload) y los dos límites en gaceta.ini (y docker compose restart php)." subidas
check "Un solo administrador (no «admin») y «redaccion» como editor" \
      "Apartado 10: Usuarios › Añadir nuevo usuario, redaccion con el perfil Editor." usuarios
check "Sin editor de ficheros (DISALLOW_FILE_EDIT) y wp-config.php en 640" \
      "Apartado 11.1: el define en wp-config.php, entre «Add any custom values…» y «That's all, stop editing!», y chmod 640." editor_off
check "xmlrpc.php cerrado (403)" \
      "Apartado 11.2: location = /xmlrpc.php { deny all; } en gaceta.conf, y nginx -t y nginx -s reload." xmlrpc
check "PHP en uploads no se ejecuta; wp-config.php y readme.html, cerrados" \
      "Apartado 11.2: las reglas deny, ANTES de location ~ \\.php$." ficheros
check "Otro CMS: DokuWiki en wiki.localhost, sin install.php y con data/ cerrada" \
      "Apartado 12: wiki.conf (un solo server, sin default_server), docker compose restart nginx, el instalador y rm www/wiki/install.php." wiki
echo
echo "Resultado: $ok de $total"
[ "$ok" -eq "$total" ]
