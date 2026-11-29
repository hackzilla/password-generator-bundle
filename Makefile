cs:
	php-cs-fixer fix --verbose

cs_dry_run:
	php-cs-fixer fix --verbose --dry-run

test:
	php vendor/bin/phpunit

analyse:
	php vendor/bin/phpstan analyse

test-matrix:
	sh scripts/test-php-matrix.sh
