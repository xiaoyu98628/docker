#!/bin/bash

set -e

# 独立执行初始化脚本，加载官方入口提供的 SQL 连接函数。
. /usr/local/bin/docker-entrypoint.sh
docker_setup_env mysqld

# 官方入口已创建用户，此处沿用开发账户的全库授权方式。
if [ -n "${MYSQL_USER:-}" ] && [ -n "${MYSQL_PASSWORD:-}" ]; then
  # 固定 SQL 字符串转义规则，用户名中的单引号使用两个单引号表示。
  mysql_user="${MYSQL_USER//\'/\'\'}"
  docker_process_sql --binary-mode <<SQL
SET SESSION sql_mode='NO_BACKSLASH_ESCAPES';
GRANT ALL PRIVILEGES ON *.* TO '${mysql_user}'@'%';
SQL
fi
