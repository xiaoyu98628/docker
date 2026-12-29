# 在 Docker 中安装 PHP 扩展

## 在项目中配置扩展

要在重建容器后保留扩展，请编辑对应 PHP 版本的 `.env`，将扩展名加入 `PHP_EXTENSIONS`，然后重新构建镜像并重建容器。软件源设置、版本锁定和重建命令见 [PHP 容器使用说明](../README.md#2-配置-alpine-软件源和-php-扩展)。

如果只想临时测试一个扩展，可以在运行中的容器内使用 [install-php-extensions](https://github.com/mlocati/install-php-extensions)。例如，在项目根目录执行以下命令，给 `php82` 添加 `bcmath`。

```shell
docker compose exec php82 install-php-extensions bcmath
docker compose exec php82 php --ri bcmath
```

以上命令用 PHP CLI 检查扩展。已运行的 PHP-FPM 进程需要重启才能加载新增扩展。直接调用安装器时，如需[指定扩展版本](https://github.com/mlocati/install-php-extensions#specifying-the-versions)，使用 `扩展名:版本号` 的写法。

## 使用官方 PHP 镜像自带的命令

需要手动编译扩展或定制编译参数时，可以使用[官方 PHP 镜像的辅助命令](https://github.com/docker-library/docs/blob/master/php/README.md#how-to-install-more-php-extensions)。以下示例中的扩展版本和路径取决于基础镜像。

### docker-php-source

`docker-php-source extract` 将 PHP 源码解压到 `/usr/src/php`，其中的 `ext` 目录包含内置扩展源码。`docker-php-source delete` 删除解压后的目录。

```shell script
root@803cbcf702a4:/usr/src# ls -l
total 11896 #此时，并没有php目录
-rw-r--r-- 1 root root 12176404 Jun 28 03:23 php.tar.xz
-rw-r--r-- 1 root root      801 Jun 28 03:23 php.tar.xz.asc

root@803cbcf702a4:/usr/src# docker-php-source extract
root@803cbcf702a4:/usr/src# ls -l
total 11900 #此时，生产了php目录，里面还有一些文件，由于篇幅问题，就不进去查看了
drwxr-xr-x 14 root root     4096 Aug  9 09:01 php
-rw-r--r--  1 root root 12176404 Jun 28 03:23 php.tar.xz
-rw-r--r--  1 root root      801 Jun 28 03:23 php.tar.xz.asc

root@803cbcf702a4:/usr/src# docker-php-source delete
root@803cbcf702a4:/usr/src# ls -l
total 11896 #此时，将已创建 php 目录给删除了
-rw-r--r-- 1 root root 12176404 Jun 28 03:23 php.tar.xz
-rw-r--r-- 1 root root      801 Jun 28 03:23 php.tar.xz.asc

root@803cbcf702a4:/usr/src#
```

### docker-php-ext-enable

`docker-php-ext-enable` 为已经安装的扩展写入加载配置。例如，使用 PECL 安装 Redis 扩展后，可以执行 `docker-php-ext-enable redis` 启用它。

**案例**

```shell script
# 查看现有可以启动的扩展
root@517b9c67507a:/usr/local/etc/php# ls /usr/local/lib/php/extensions/no-debug-non-zts-20170718/
opcache.so  redis.so  sodium.so
root@517b9c67507a:/usr/local/etc/php#

# 查看redis 扩展是否可以启动
root@517b9c67507a:/usr/local/etc/php# php -m | grep redis
root@517b9c67507a:/usr/local/etc/php#

# 启动 redis 扩展
root@517b9c67507a:/usr/local/etc/php# docker-php-ext-enable redis
# 启动 成功
root@517b9c67507a:/usr/local/etc/php# php -m | grep redis
redis
root@517b9c67507a:/usr/local/etc/php#

# 此示例使用未挂载 php.ini 的基础镜像。项目的 Compose 配置会挂载对应版本的 php.ini。

root@517b9c67507a:/usr/local/etc/php# php -i | grep -A 5 php.ini
Configuration File (php.ini) Path => /usr/local/etc/php
Loaded Configuration File => (none)
# 核心是 /usr/local/etc/php/conf.d 目录下的扩展配置文件
Scan this dir for additional .ini files => /usr/local/etc/php/conf.d
Additional .ini files parsed => /usr/local/etc/php/conf.d/docker-php-ext-redis.ini,
/usr/local/etc/php/conf.d/docker-php-ext-sodium.ini

root@517b9c67507a:/usr/local/etc/php#
```

### docker-php-ext-install

`docker-php-ext-install` 从源码编译、安装并启用扩展。可以传入 `/usr/src/php/ext` 下的目录名或扩展源码的绝对路径。

```shell script
docker-php-ext-install "源码包目录名"
```

下面演示手动安装 Redis 扩展的过程。移除 `conf.d` 中的加载配置会禁用扩展，扩展文件仍保留在容器中。

```shell script
# 禁用已加载的 Redis 扩展
root@803cbcf702a4:/usr/local# rm -rf /usr/local/etc/php/conf.d/docker-php-ext-redis.ini
root@803cbcf702a4:/usr/local# php -m 
[PHP Modules]
Core
ctype
curl
date
...
session
zlib

[Zend Modules]

root@803cbcf702a4:/usr/local#

# 在基础镜像中手动编译 Redis 扩展。本项目的 sample.env 已默认包含 redis。

root@803cbcf702a4:/# curl -L -o /tmp/reids.tar.gz https://codeload.github.com/phpredis/phpredis/tar.gz/5.0.2

root@803cbcf702a4:/# cd /tmp
root@517b9c67507a:/tmp# tar -xzf reids.tar.gz
root@517b9c67507a:/tmp# ls
phpredis-5.0.2  reids.tar.gz
root@517b9c67507a:/tmp# docker-php-source extract
root@517b9c67507a:/tmp# mv phpredis-5.0.2 /usr/src/php/ext/phpredis

#检查移过去的插件源码包是否存在
root@517b9c67507a:/tmp# ls -l /usr/src/php/ext | grep redis
drwxrwxr-x  6 root root 4096 Jul 29 15:04 phpredis
root@517b9c67507a:/tmp# docker-php-ext-install phpredis

# 检查redis 扩展是否已经安装上
root@517b9c67507a:/tmp# php -m | grep redis
redis
root@517b9c67507a:/tmp#
```

### docker-php-ext-configure

`docker-php-ext-configure` 用来指定编译选项。以下示例为 PHP 8.2 的 GD 扩展启用 FreeType、JPEG 和 WebP 支持。

```dockerfile
FROM php:8.2-fpm-alpine
RUN apk add --no-cache libjpeg-turbo-dev libwebp-dev libpng-dev freetype-dev \
    && docker-php-ext-configure gd --with-freetype --with-jpeg --with-webp \
    && docker-php-ext-install -j"$(nproc)" gd
```
