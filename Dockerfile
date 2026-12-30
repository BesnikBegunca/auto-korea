FROM php:8.3-apache
RUN a2enmod rewrite headers expires deflate \
 && { echo 'upload_max_filesize=10M'; echo 'post_max_size=12M'; echo 'expose_php=Off'; echo 'opcache.enable=1'; echo 'memory_limit=128M'; } > /usr/local/etc/php/conf.d/ak.ini \
 && sed -ri 's!^ServerTokens .*!ServerTokens Prod!' /etc/apache2/conf-available/security.conf \
 && echo 'ServerName localhost' >> /etc/apache2/apache2.conf
# Faturat: PDF me vulë dhe nënshkrim digjital
COPY fatura/requirements.txt /tmp/fatura.txt
RUN apt-get update && apt-get install -y --no-install-recommends python3-venv && python3 -m venv /opt/fatura && /opt/fatura/bin/pip install --no-cache-dir -q -r /tmp/fatura.txt && rm -rf /var/lib/apt/lists/*
COPY fatura /var/www/fatura
COPY docker/apache.conf /etc/apache2/sites-available/000-default.conf
COPY docker/nis.sh /usr/local/bin/nis
COPY src /var/www/src
COPY public /var/www/html
RUN chmod +x /usr/local/bin/nis
ENV DATA_DIR=/data
CMD ["nis"]
