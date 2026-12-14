#!/bin/sh
# Arranque del contenedor «php»: la primera vez copia WordPress a www/gaceta y DokuWiki a www/wiki (si están vacías)
# y arranca PHP-FPM. Es lo que harías en un servidor: descargar, descomprimir en la carpeta de la web.
set -e
for par in wordpress:gaceta wiki:wiki; do
    origen=/opt/${par%%:*}; destino=/var/www/${par##*:}
    if [ ! -e "$destino/index.php" ] && [ ! -e "$destino/doku.php" ]; then
        mkdir -p "$destino"; cp -a "$origen/." "$destino/"; echo "Copiado $origen → $destino"
    fi
done
# PHP-FPM trabaja con TU usuario, para que todo lo de www/ siga siendo tuyo. Tu usuario, visto desde dentro, es el dueño
# de este script (viene en tu kit): con Docker normal, tu número (1000, 1001…); con Docker sin root o Docker Desktop, 0
# (root dentro del contenedor = tú fuera). El chown -R también arregla lo que se quedó a nombre de otro.
yo=$(stat -c %u /lab/arranque-php.sh); grupo=$(stat -c %g /lab/arranque-php.sh)
chown -R "$yo:$grupo" /var/www/gaceta /var/www/wiki
socat TCP-LISTEN:8450,fork,reuseaddr,bind=127.0.0.1 TCP:nginx:8450 &   # WordPress → sí mismo (ver docker-compose.yml)
if [ "$yo" = 0 ]; then
    sed -i 's/^user = .*/user = root/; s/^group = .*/group = root/' /usr/local/etc/php-fpm.d/www.conf
    exec php-fpm -R
fi
usermod -o -u "$yo" www-data; groupmod -o -g "$grupo" www-data
exec php-fpm
