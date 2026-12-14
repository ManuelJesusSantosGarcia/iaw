#!/usr/bin/env bash
# nube.sh — La nube de Ola Brava con un solo login. Junta, en orden, las órdenes que he lanzado a mano en A5 y A6.
# Se lanza desde esta carpeta, con el escenario arrancado:  bash nube.sh
# Las contraseñas salen de .env: aquí no hay ninguna.
source .env
occ() { docker compose exec -T -u www-data nube php occ "$@"; }
kc()  { docker compose exec -T -e HOME=/tmp sso /opt/keycloak/bin/kcadm.sh "$@"; }

echo "— A5 · La base de datos y Nextcloud —"
docker compose exec -T db mariadb -uroot -p"$BD_ROOT_CLAVE" -e "
  CREATE DATABASE IF NOT EXISTS nube CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
  CREATE USER IF NOT EXISTS 'nube'@'%' IDENTIFIED BY '$NUBE_BD_CLAVE';
  GRANT ALL ON nube.* TO 'nube'@'%';"
# ✍️ A5: instalar Nextcloud con occ, su dirección y las apps de la escuela

# ✍️ A6: Keycloak (el realm, los grupos, las personas, el cliente) y que Nextcloud se fíe de él
