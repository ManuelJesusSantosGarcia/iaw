# Laboratorio Docker — UD7 WordPress: instalarlo bien (IAW · ASIR 2.º)

Nada instalado en el ordenador: solo Docker.

```
navegador ──HTTPS :8450──▶ nginx ──FastCGI──▶ php (PHP-FPM 8.3 + extensiones de WordPress) ──▶ db (MariaDB 11.4)
                                               admin (wp-cli + mariadb) ─────────────────────┘   red «interna»
```

```bash
docker compose up -d --build              # 1.ª vez necesita internet (descarga WordPress en español y DokuWiki)
docker compose exec db mariadb -u root -p # MariaDB como root, dentro del servidor de base de datos (contraseña: raiz-del-lab)
bash comprobar.sh                         # 10 comprobaciones (en el estado inicial: 0 de 10); en la primera que falla, a qué apartado de la web ir
docker compose logs php                   # los errores de PHP (el «error crítico» de WordPress, explicado)
docker compose down                       # al terminar (la base de datos sigue en el volumen «datos»)
docker compose down -v                    # borra también la base de datos
```

- **Una sola dirección:** https://gaceta.localhost:8450 (la wiki, https://wiki.localhost:8450). Entra siempre por ahí,
  nunca por `localhost:8450`: WordPress guarda en la base de datos la dirección con la que se instaló.
- Qué se edita (en el ordenador, sin entrar al contenedor):
    - `servidor/nginx/gaceta.conf` → `docker compose exec nginx nginx -t` y, si dice `test is successful`,
      `docker compose exec nginx nginx -s reload`;
    - `servidor/nginx/wiki.conf` (nuevo, sesión 2) → `docker compose restart nginx`, que lo enlaza. Si después no carga
      ninguna web, `docker compose logs nginx` dice por qué (lo típico: `duplicate default server`);
    - `servidor/php/gaceta.ini` → `docker compose restart php`;
    - `www/gaceta/wp-config.php` → se nota al recargar.
- **Estado inicial de clase:** `www/gaceta` y `www/wiki` con WordPress y DokuWiki recién descomprimidos (los copia el
  contenedor `php` la primera vez); sin base de datos ni usuario; sin `wp-config.php`; Nginx sin `try_files` hacia
  WordPress, sin `client_max_body_size` y sin cerrar nada; PHP con los límites de subida por defecto (2M y 8M).
- Logs en `logs/` (`gaceta_error.log`, `wiki_error.log`); los de PHP, con `docker compose logs php`.

