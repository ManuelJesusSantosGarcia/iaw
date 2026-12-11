#!/bin/sh
# Arranque del contenedor «php»: la primera vez copia WordPress a www/cumbres (si está vacía) y arranca PHP-FPM.
set -e
if [ ! -e /var/www/cumbres/index.php ]; then
    mkdir -p /var/www/cumbres; cp -a /opt/wordpress/. /var/www/cumbres/; echo "Copiado WordPress → /var/www/cumbres"
fi
# PHP-FPM trabaja con TU usuario, para que todo lo de www/ siga siendo tuyo. Tu usuario, visto desde dentro, es el dueño
# de este script (viene en tu kit): con Docker normal, tu número (1000, 1001…); con Docker sin root o Docker Desktop, 0
# (root dentro del contenedor = tú fuera). El chown -R también arregla lo que se quedó a nombre de otro.
yo=$(stat -c %u /lab/arranque-php.sh); grupo=$(stat -c %g /lab/arranque-php.sh)
chown -R "$yo:$grupo" /var/www/cumbres
socat TCP-LISTEN:8454,fork,reuseaddr,bind=127.0.0.1 TCP:nginx:8454 &   # WordPress → sí mismo (ver compose.yaml)
if [ "$yo" = 0 ]; then
    sed -i 's/^user = .*/user = root/; s/^group = .*/group = root/' /usr/local/etc/php-fpm.d/www.conf
    exec php-fpm -R
fi
usermod -o -u "$yo" www-data; groupmod -o -g "$grupo" www-data
exec php-fpm
