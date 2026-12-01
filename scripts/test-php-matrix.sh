#!/bin/sh
set -eu

cd "$(dirname "$0")/.."

if [ "$#" -eq 0 ]; then
    set -- '8.2:7.4:lowest' '8.2:7.4:highest' '8.3:7.4:highest' \
        '8.4:7.4:highest' '8.4:8.2:highest' '8.5:7.4:highest' \
        '8.5:8.2:highest' '8.6:7.4:highest' '8.6:8.2:highest'
fi

for combination do
    php_version=${combination%%:*}
    rest=${combination#*:}
    symfony_version=${rest%%:*}
    dependencies=${rest#*:}

    echo "PHP $php_version / Symfony $symfony_version / $dependencies"
    docker run --rm -v "$PWD:/src:ro" -w /app \
        -e SYMFONY_VERSION="$symfony_version" -e DEPENDENCIES="$dependencies" \
        "php:$php_version-cli-alpine" sh -eu -c '
            apk add --no-cache curl git unzip >/dev/null
            if ! php -m | grep -qx mbstring; then
                apk add --no-cache oniguruma-dev >/dev/null
                docker-php-ext-install -j2 mbstring >/dev/null
            fi
            cp -R /src/Controller /src/DependencyInjection /src/Entity /src/Exception \
                /src/Form /src/Resources /src/Tests /app/
            cp /src/HackzillaPasswordGeneratorBundle.php /src/composer.json \
                /src/phpunit.xml.dist /src/phpstan.neon.dist /app/
            curl --compressed -fsSL https://getcomposer.org/composer-stable.phar -o /tmp/composer.phar
            php /tmp/composer.phar require --no-update \
                "symfony/framework-bundle:$SYMFONY_VERSION.*" \
                "symfony/form:$SYMFONY_VERSION.*" \
                "symfony/twig-bundle:$SYMFONY_VERSION.*" \
                "symfony/serializer:$SYMFONY_VERSION.*"
            if [ "$DEPENDENCIES" = lowest ]; then
                php /tmp/composer.phar update --prefer-dist --prefer-lowest --prefer-stable --no-interaction --no-progress
            else
                php /tmp/composer.phar update --prefer-dist --no-interaction --no-progress
            fi
            php vendor/bin/phpunit
            php vendor/bin/phpstan analyse --no-progress
        '
done
