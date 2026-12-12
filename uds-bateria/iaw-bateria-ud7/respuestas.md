# Explícalo con tus palabras

Cuando tengas el comprobador en verde, contesta aquí sin mirar los apuntes (2–4 líneas cada una).
Es lo que te preguntarán en la defensa de la práctica.

1. ¿Por qué WordPress entra en MariaDB con su propio usuario y no con `root`? ¿Qué podría pasar si `cumbres_web` tuviera
   `ON *.*`?
WordPress utiliza su propio usuario por seguridad, para tener permisos únicamente sobre la base de datos cumbres. Si cumbres_web tuviera todos los permisos sobre *.*, podría acceder, modificar o eliminar información de otras bases de datos del servidor.
2. ¿Qué guarda `wp-config.php` y qué guarda la base de datos? Si mañana cambias la contraseña de `cumbres_web`, ¿qué dos
   sitios tienes que tocar?
El fichero wp-config.php guarda los datos de conexión a MariaDB, las claves de seguridad y el prefijo de las tablas. La base de datos almacena las entradas, páginas, usuarios y ajustes de WordPress.Si cambio la contraseña de cumbres_web, tengo que actualizarla en MariaDB y en wp-config.php.

3. Explica por qué `/pico-del-aguila/` da 404 sin la línea `try_files … /index.php?$args` y 200 con ella. ¿Qué fichero
   existe de verdad en el disco?
Sin la configuración de try_files, Nginx busca un fichero o directorio llamado pico-del-aguila que no existe y devuelve un error 404.

Con try_files, la petición se envía a WordPress, que busca el contenido en la base de datos y genera la página. El fichero que realmente existe es index.php.
4. Subes una foto de 14 MB y falla. ¿Cómo sabes si ha sido Nginx o PHP? ¿Qué tres valores tienen que estar de acuerdo?
Si Nginx rechaza la subida, devuelve un error HTTP 413. Si el problema está en PHP, WordPress puede mostrar un error de tamaño máximo o recibir el formulario vacío.

Los tres parámetros que deben estar coordinados son:
- client_max_body_size: límite de Nginx.
- upload_max_filesize: tamaño máximo del archivo en PHP.
- post_max_size: tamaño máximo de la petición POST en PHP.
5. ¿En qué se diferencia DokuWiki de WordPress por dentro? ¿Por qué hay que cerrar `data/` y `conf/` en Nginx y en
   WordPress no hay una carpeta así?
WordPress utiliza MariaDB para almacenar su contenido, mientras que DokuWiki guarda las páginas, los usuarios y los permisos en ficheros, sin necesitar una base de datos.

Hay que proteger data/ y conf/ mediante Nginx porque contienen páginas, versiones anteriores, información de usuarios y configuraciones internas que no deben ser accesibles directamente desde el navegador.
