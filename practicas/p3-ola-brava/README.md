# Ola Brava · Práctica 3 · la web y las cuentas

Kit de partida de la Práctica 3 de IAW (UD7, UD8 y UD9). Se descomprime en la raíz de tu repositorio de IAW y se trabaja
en la rama `main`. El enunciado explica cada paso: aquí solo tienes el resumen.

| Carpeta | Qué es | Apartados | Se abre en |
|---|---|---|---|
| `web/` | La web de la escuela: Nginx, PHP, MariaDB y WP-CLI | Paso 0 y A1 a A4 | http://olabrava.localhost:8470 |
| `cuentas/` | La nube (Nextcloud) y las cuentas (Keycloak) | A5 y A6 | http://nube.localhost:8471 · http://sso.localhost:8472 |

## Órdenes de cada día

Desde `web/`:

```bash
docker compose up -d                                    # arrancar la web
docker compose exec admin bash                          # entrar en WP-CLI (la orden wp)
docker compose exec admin bash /trabajo/olabrava.sh     # tu script: informe, exportar, copia, restaurar
docker compose stop                                     # pararla sin perder nada (NUNCA down -v: borra la base)
```

Desde `cuentas/` (la primera vez, antes: `cp .env.ejemplo .env` y cambia las contraseñas):

```bash
docker compose up -d
bash nube.sh                                            # tu script de la nube y las cuentas
docker compose down                                     # pararla (aquí sí vale -v: se rehace con nube.sh)
```

## Lo que no va a Git

`web/wordpress/` (WordPress entero, con `wp-config.php`), `web/trabajo/exportar/` y `cuentas/.env`. Ya los deja fuera el
`.gitignore` de cada carpeta. Antes de cada `git add .`, mira `git status --short`.
