# Respuestas de la batería UD8

1. WP-CLI permite repetir y programar tareas y ejecutar cambios desde la terminal aunque el escritorio de WordPress no cargue. Por ejemplo, el club puede programar una copia nocturna y guardar el resultado en un registro.

2. Ejecutar `montar.sh` varias veces deja el mismo estado final. Antes de crear un usuario consulto si existe y antes de borrar un plugin consulto si sigue instalado.

3. Sin `--reassign`, WP-CLI avisa de que se eliminarán las entradas asociadas si confirmo la baja. Con `--reassign`, las entradas pasan al usuario elegido, en este caso a presidencia.

4. La copia contiene la base de datos en SQL y un archivo de `wp-content` con temas, plugins y medios. La restauración comprueba que ambos archivos tengan contenido y que el archivo comprimido pueda extraerse antes de sustituir archivos o importar la base.

5. `wp search-replace` entiende los datos serializados de WordPress y actualiza también la longitud de las cadenas. `--skip-columns=guid` conserva los identificadores de las entradas para que los lectores RSS no las confundan con noticias nuevas.
