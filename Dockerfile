FROM php:8-apache

# Install system dependencies, MySQL client, and common PHP extensions
RUN apt-get update && apt-get install -y \
    wget \
    zip \
    unzip \
    mariadb-client \
    git \
    openssl \
    ca-certificates \
    msmtp-mta \
    mailutils \
    && rm -rf /var/lib/apt/lists/*
# Ensure system CA bundle is generated for msmtp TLS
RUN update-ca-certificates || true
# Copy generated system CA bundle to a location outside /etc/ssl so it's available
# even if /etc/ssl is bind-mounted at runtime
RUN mkdir -p /usr/local/share/ca-certificates && \
        if [ -f /etc/ssl/certs/ca-certificates.crt ]; then \
            cp /etc/ssl/certs/ca-certificates.crt /usr/local/share/ca-certificates/ca-certificates.crt && \
            chmod 644 /usr/local/share/ca-certificates/ca-certificates.crt; \
        fi

# Install useful PHP extensions (adjust as needed for your application)
# The docker-php-ext-install command automates much of the process

# RUN php -m

#RUN docker-php-ext-install pdo pdo_mysql mysqli opcache
RUN docker-php-ext-install pdo pdo_mysql mysqli

# Enable Apache rewrite module (useful for URL rewriting)
RUN a2enmod rewrite

# enable SSL modules
RUN a2enmod ssl && a2enmod socache_shmcb

# Do not bake private keys into the image. SSL certs/keys are mounted at runtime.
# Copy Apache site config into Debian/Ubuntu Apache paths and enable it.
COPY ./conf/httpd-ssl.conf /etc/apache2/sites-available/ssl-site.conf
RUN a2ensite ssl-site.conf || true

# Set a global ServerName to silence Apache startup warning
RUN echo 'ServerName cyrusbavarian.com' >> /etc/apache2/apache2.conf

# Enable ACME challenge path on port 80 for certbot HTTP-01
COPY ./conf/acme-challenge.conf /etc/apache2/conf-available/acme-challenge.conf
RUN a2enconf acme-challenge || true

# Copy application source code into the container's web root
# Make sure your application files are in the same directory as the Dockerfile
COPY ./src/ /var/www/html/

# custom php.ini
COPY ./conf/php.ini /usr/local/etc/php/conf.d/php_no_warnings.ini

# Create webroot for certbot ACME challenges
RUN mkdir -p /var/www/certbot && chown -R www-data:www-data /var/www/certbot

# Add container prestart script to ensure cert paths exist before Apache starts
COPY ./scripts/prestart.sh /usr/local/bin/prestart.sh
RUN chmod +x /usr/local/bin/prestart.sh

# Copy a minimal msmtp system config into the image (can be overridden by mounting /etc/msmtprc)
COPY ./conf/msmtprc /etc/msmtprc
# Ensure www-data can read msmtprc (root-owned, www-data group) and create logfile
RUN chown root:www-data /etc/msmtprc && chmod 0640 /etc/msmtprc && \
    touch /var/log/msmtp.log && chown www-data:www-data /var/log/msmtp.log || true

# Use prestart script as the container CMD so it can prepare cert files then launch Apache
CMD ["/usr/local/bin/prestart.sh"]

# Expose port 80 (HTTP) and 443 (HTTPS)
EXPOSE 80 443
