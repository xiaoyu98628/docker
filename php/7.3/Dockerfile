# 指定基于 php:7.3-fpm-alpine 创建
FROM php:7.3-fpm-alpine

# 维护者信息
LABEL maintainer="XiaoYu <1765841705@qq.com>" \
    version="7.3" \
    description="PHP 7.3 FPM with common extensions based on Alpine Linux"

ARG CONTAINER_PACKAGE_URL
ARG PHP_EXTENSIONS
ARG COMPOSER_IMAGE_URL
ARG TZ

ENV EXTENSIONS=",${PHP_EXTENSIONS},"

# 兼容 Alpine 新旧软件源地址，保留版本和仓库路径
RUN if [ -n "${CONTAINER_PACKAGE_URL}" ]; then \
        sed -i -E "s|://(dl-)?cdn\.alpinelinux\.org/(alpine/)?|://${CONTAINER_PACKAGE_URL}/alpine/|g" /etc/apk/repositories; \
    fi

# 修改时间
RUN if [ -n "${TZ}" ]; then apk add --no-cache --virtual .fetch-deps tzdata && cp -r "/usr/share/zoneinfo/${TZ}" /etc/localtime && echo "${TZ}" > /etc/timezone && apk del .fetch-deps; fi

# 引入 composer
COPY --from=composer/composer:latest /usr/bin/composer /usr/bin/composer
# 引入最新版 install-php-extensions，跟进 PHP 7.3 扩展支持
COPY --from=ghcr.io/mlocati/install-php-extensions:latest /usr/bin/install-php-extensions /usr/local/bin/

# 入口脚本在启动前清理残留的 PHP-FPM socket
COPY ./scripts/docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh

# 将 Windows 的 CRLF 转换为 LF，并为入口脚本设置执行权限
RUN apk add --no-cache --virtual .dos-deps dos2unix \
    && dos2unix /usr/local/bin/docker-entrypoint.sh \
    && chmod +x /usr/local/bin/docker-entrypoint.sh \
    && apk del .dos-deps

# 更新包索引 安装扩展
RUN apk update && apk upgrade \
    && if [ -n "${PHP_EXTENSIONS}" ]; \
        then \
            echo "---------- Install PHP extensions ----------" \
            && PHP_EXTENSION_LIST="" \
            && if [ -z "${EXTENSIONS##*,phalcon,*}" ]; then PHP_EXTENSION_LIST="psr"; fi \
            && for PHP_EXTENSION in $(printf '%s' "${PHP_EXTENSIONS}" | tr ',' ' '); do \
                case "${PHP_EXTENSION}" in \
                    redis) PHP_EXTENSION="redis:6.0.2" ;; \
                    swoole) PHP_EXTENSION="swoole:4.8.13" ;; \
                    xdebug) PHP_EXTENSION="xdebug:3.1.6" ;; \
                    mongodb) PHP_EXTENSION="mongodb:1.16.2" ;; \
                    amqp) PHP_EXTENSION="amqp:1.11.0" ;; \
                    protobuf) PHP_EXTENSION="protobuf:3.24.4" ;; \
                    phalcon) PHP_EXTENSION="phalcon:4.1.2" ;; \
                    psr) \
                        if [ -z "${EXTENSIONS##*,phalcon,*}" ]; then continue; fi; \
                        PHP_EXTENSION="psr" \
                        ;; \
                esac; \
                PHP_EXTENSION_LIST="${PHP_EXTENSION_LIST} ${PHP_EXTENSION}"; \
            done \
            && if [ -z "${EXTENSIONS##*,phalcon,*}" ]; then export CFLAGS="-Wno-incompatible-pointer-types"; fi \
            && install-php-extensions ${PHP_EXTENSION_LIST}; \
        fi \
    && if [ -z "${EXTENSIONS##*,swoole,*}" ]; \
        then \
            echo "---------- Configure swoole ----------" \
            && echo "[swoole]" >> /usr/local/etc/php/conf.d/docker-php-ext-swoole.ini \
            && echo "swoole.enable_fiber_mock = On" >> /usr/local/etc/php/conf.d/docker-php-ext-swoole.ini; \
        fi \
    && if [ -z "${EXTENSIONS##*,xdebug,*}" ]; \
        then \
            echo "---------- Configure xdebug ----------" \
            && echo "[xdebug]" >> /usr/local/etc/php/conf.d/docker-php-ext-xdebug.ini \
            && echo "xdebug.mode = debug" >> /usr/local/etc/php/conf.d/docker-php-ext-xdebug.ini \
            && echo "xdebug.start_with_request = yes ; 请求开始时自动开启" >> /usr/local/etc/php/conf.d/docker-php-ext-xdebug.ini \
            && echo "xdebug.start_upon_error = yes" >> /usr/local/etc/php/conf.d/docker-php-ext-xdebug.ini \
            && echo "xdebug.discover_client_host = true" >> /usr/local/etc/php/conf.d/docker-php-ext-xdebug.ini \
            && echo "xdebug.client_port = 9010" >> /usr/local/etc/php/conf.d/docker-php-ext-xdebug.ini \
            && echo "xdebug.idekey = PHPSTORM" >> /usr/local/etc/php/conf.d/docker-php-ext-xdebug.ini \
            && echo "xdebug.client_host = host.docker.internal ;phpstorm 官方文档上面有写 https://www.jetbrains.com/help/phpstorm/configuring-xdebug.html#feac0d97" >> /usr/local/etc/php/conf.d/docker-php-ext-xdebug.ini; \
        fi \
    && if [ -z "${EXTENSIONS##*,grpc,*}" ]; \
        then \
            echo "---------- Configure grpc ----------" \
            && echo "[grpc]" >> /usr/local/etc/php/conf.d/docker-php-ext-grpc.ini \
            && echo "grpc.enable_fork_support = 1" >> /usr/local/etc/php/conf.d/docker-php-ext-grpc.ini; \
        fi \
    # 替换 composer 镜像 \
    && if [ -n "${COMPOSER_IMAGE_URL}" ]; then composer config -g repo.packagist composer ${COMPOSER_IMAGE_URL}; fi \
    && echo "---------- Install supervisor ----------" \
    && apk add --no-cache supervisor \
    # 删除 pecl 下载的扩展包 \
    && rm -rf /tmp/pear \
    # 删除 apk 下载的包 \
    && rm -rf /var/cache/apk/*

# iconv 扩展问题，alpine 自带的 gnu-libiconv 版本高，需要降低版本
# fix: https://github.com/docker-library/php/issues/1121
RUN apk add --no-cache --repository https://${CONTAINER_PACKAGE_URL}/alpine/v3.13/community gnu-libiconv=1.15-r3
ENV LD_PRELOAD /usr/lib/preloadable_libiconv.so php

ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]
CMD ["supervisord", "-c", "/etc/supervisord.conf", "-n"]
