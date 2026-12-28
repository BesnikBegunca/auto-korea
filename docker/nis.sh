#!/bin/sh
set -e
export PORT="${PORT:-8080}"
echo "Listen ${PORT}" > /etc/apache2/ports.conf
# mod_php punon vetëm me prefork
a2dismod -q -f mpm_event mpm_worker 2>/dev/null || true
a2enmod -q mpm_prefork
mkdir -p "$DATA_DIR"
chown -R www-data:www-data "$DATA_DIR"
# Raportet që mungojnë merren një nga një, në prapavijë
(sleep 20; su -s /bin/sh www-data -c 'php /var/www/src/mblidh.php') &
# Njoftimet; nëse ndalet, niset përsëri
(sleep 5; while true; do su -s /bin/sh www-data -c 'php /var/www/src/punetori.php' || true; sleep 5; done) &
exec apache2-foreground
