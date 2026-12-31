#!/bin/sh
set -eu

db_password=$(cat /run/secrets/db_password)
root_password=$(cat /run/secrets/db_root_password)
mkdir -p /run/mysqld
chown mysql:mysql /run/mysqld /var/lib/mysql

# First start only: create the system tables, the database and the accounts.
if [ ! -f /var/lib/mysql/.ready ]; then
    mariadb-install-db --user=mysql --datadir=/var/lib/mysql --skip-test-db
    mariadbd --user=mysql --bootstrap <<SQL
FLUSH PRIVILEGES;
CREATE DATABASE IF NOT EXISTS \`$DB_NAME\`;
CREATE USER IF NOT EXISTS '$DB_USER'@'%' IDENTIFIED BY '$db_password';
GRANT ALL PRIVILEGES ON \`$DB_NAME\`.* TO '$DB_USER'@'%';
ALTER USER 'root'@'localhost' IDENTIFIED BY '$root_password';
SQL
    touch /var/lib/mysql/.ready
fi

# exec makes the server PID 1.
exec mariadbd --user=mysql --bind-address=0.0.0.0 --port="$DB_PORT"
