#!/usr/bin/env bash
set -euo pipefail
wp() { command wp --path=/var/www/cumbres "$@"; }

pagina() {
    local slug=$1 titulo=$2 id
    shift 2
    id=$(wp post list --post_type=page --post_status=any --name="$slug" --field=ID)
    if [[ -n "$id" ]]; then
        wp post update "$id" --post_title="$titulo" --post_status=publish "$@"
    else
        wp post create --post_type=page --post_name="$slug" --post_title="$titulo" --post_status=publish "$@"
    fi
}

wp user get tesoreria >/dev/null 2>&1 || wp user create tesoreria tesoreria@cumbres.localhost --role=editor \
    --display_name='Tesorería' --user_pass=Tesoreria-Cumbres-2026
wp role exists revisor >/dev/null 2>&1 || wp role create revisor Revisor --clone=contributor
wp cap add revisor edit_others_posts
if wp user get revision >/dev/null 2>&1; then
    wp user set-role revision revisor
else
    wp user create revision revision@cumbres.localhost --role=revisor --porcelain
fi
if wp user get antiguo >/dev/null 2>&1; then
    wp user delete antiguo --reassign="$(wp user get presidencia --field=ID)" --yes
fi

for plugin in hello akismet; do
    if wp plugin is-installed "$plugin"; then
        if wp plugin is-active "$plugin"; then wp plugin deactivate "$plugin"; fi
        wp plugin delete "$plugin"
    fi
done
for plugin in contact-form-7 wordpress-importer; do
    if ! wp plugin is-installed "$plugin"; then wp plugin install "$plugin"; fi
    if ! wp plugin is-active "$plugin"; then wp plugin activate "$plugin"; fi
done
formularios=$(wp post list --post_type=wpcf7_contact_form --field=ID)
formulario=${formularios%%$'\n'*}
[[ -n "$formulario" ]] || { echo 'Contact Form 7 no ha creado un formulario' >&2; exit 1; }
pagina contacto Contacto --post_content="[contact-form-7 id=\"$formulario\"]"
wp option update comment_moderation 1
wp option update close_comments_for_old_posts 1
wp option update close_comments_days_old 30
if ! wp theme is-installed twentytwentyfive; then wp theme install twentytwentyfive; fi
if ! wp theme is-active twentytwentyfive; then wp theme activate twentytwentyfive; fi
temas=$(wp theme list --status=inactive --field=name)
while IFS= read -r tema; do
    if [[ -n "$tema" ]]; then wp theme delete "$tema"; fi
done <<< "$temas"
pagina quienes-somos 'Quiénes somos' --page_template=page-no-title

wp import /trabajo/salidas-2025.xml --authors=skip --user=presidencia
wp option update posts_per_rss 5
wp option update rss_use_excerpt 1
pagina avisos Avisos --post_content='<!-- wp:rss {"feedURL":"https://www.boe.es/rss/canal.php?c=ayudas","itemsToShow":5} /-->'
