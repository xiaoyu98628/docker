# PHP 容器问题说明

各版本的 `scripts/docker-entrypoint.sh` 会在容器启动时清理本版本残留的 PHP-FPM socket，然后执行传入的命令。构建时，Dockerfile 将脚本复制到 `/usr/local/bin/docker-entrypoint.sh`，用 `dos2unix` 转换换行符并设置执行权限。修改脚本后需要重新构建镜像并重建对应容器。

## 1 php项目挂载
打开项目跟目录的`.env` 文件，修改即可
 ```
 PROJECT_DIRECTORY=你的项目存放位置
 ```
为什么这样做
1. `.env` 文件中的 `PROJECT_DIRECTORY` 配置项，会被 `compose.yml` 文件中的 `volumes` 配置项所引用，从而实现项目跟目录的映射
2. 方便nginx和php挂载同一项目

## 2 配置 Alpine 软件源和 PHP 扩展

以 PHP 8.2 为例，编辑 `php/8.2/.env`。首次配置时，将 [`php/8.2/sample.env`](8.2/sample.env) 复制为同目录下的 `.env`。其他版本使用各自目录下的 `.env`。

```dotenv
CONTAINER_PACKAGE_URL=mirrors.aliyun.com
PHP_EXTENSIONS=pdo_mysql,opcache,redis,gd,mongodb
```

### Alpine 软件源

`CONTAINER_PACKAGE_URL` 只填镜像站域名，例如 `mirrors.aliyun.com` 或 `mirrors.ustc.edu.cn`。省略协议、路径和末尾的斜杠。Dockerfile 在构建时改写 `/etc/apk/repositories`，保留原协议、Alpine 版本及仓库名。

| 基础镜像中的地址 | 使用阿里云镜像后 |
| --- | --- |
| `https://dl-cdn.alpinelinux.org/alpine/v3.21/main` | `https://mirrors.aliyun.com/alpine/v3.21/main` |
| `https://cdn.alpinelinux.org/v3.25/community` | `https://mirrors.aliyun.com/alpine/v3.25/community` |

- **PHP 7.2～7.4、8.0～8.1** 还需要从指定镜像站的 `/alpine/v3.13/community` 安装 `gnu-libiconv`，请保留有效域名。
- **PHP 8.2～8.6** 可将 `CONTAINER_PACKAGE_URL` 留空，沿用基础镜像的默认软件源。

Composer 的镜像由 `COMPOSER_IMAGE_URL` 单独配置。

### PHP 扩展

所有版本均从 `ghcr.io/mlocati/install-php-extensions:latest` 复制 [install-php-extensions](https://github.com/mlocati/install-php-extensions)。在 `PHP_EXTENSIONS` 中用英文逗号分隔扩展名，留空可跳过额外扩展的安装。

PHP 7.2～7.4、8.0～8.1 的 Dockerfile 会为部分扩展指定版本。例如 [PHP 8.1](8.1/Dockerfile) 会把 `mongodb` 转为 `mongodb:2.5.11`。在 `.env` 里只填扩展名即可。添加扩展前可查阅[各 PHP 版本支持的扩展](https://github.com/mlocati/install-php-extensions#supported-php-extensions)。

### 重新构建并验证

确认根目录的 `compose.yml` 已引入 `php/8.2/compose.yml`，然后在项目根目录执行以下命令。`--pull` 会检查基础镜像和安装器镜像是否有更新。

```shell
docker compose build --pull php82
docker compose up -d --no-deps php82
docker compose exec php82 cat /etc/apk/repositories
docker compose exec php82 php -m
```

临时安装和手动编译的方法见 [PHP 扩展安装说明](readme/php-install-extensions.md)。

## 3 composer 的使用
1. composer 查看全局设置
   ```shell
   composer config -gl
   ```
2. 设置composer镜像为国内镜像,全局模式
   ```shell
   # phpcomposer镜像源
   composer config -g repo.packagist composer https://packagist.phpcomposer.com
   # 阿里云composer镜像源
   composer config -g repo.packagist composer https://mirrors.aliyun.com/composer
   # 腾讯云composer镜像源
   composer config -g repo.packagist composer https://mirrors.cloud.tencent.com/composer
   ```
3. 恢复composer默认镜像
   ```shell
   composer config -g --unset repos.packagist
   ```

## 4 配置xdebug
[**phpstorm 配置 xdebug**](readme/xdebug.md)

## 5 PHP慢日志没有记录问题
在Linux系统中，PHP-FPM使用 SYS_PTRACE 跟踪worker进程，但是docker容器默认又不启用这个功能，所以就导致了这个问题。  
**解决**：
1. 如果用命令行，在命令上加上： `--cap-add=SYS_PTRACE`
2. 如果用compose.yml文件，在服务中加上：
   ```yaml
    php82:
      # ...
      cap_add:
          - SYS_PTRACE
      # ...
   ```

## 6 supervisor的使用
1. supervisor的主配置文件路径：`./php版本/config/supervisor/supervisord.conf`
   > **注意**：supervisor的配置文件默认是不全的，不过在大部分默认的情况下，上面说的基本功能已经满足。
2. 子进程配置文件路径：`./php版本/config/supervisor/supervisor.d/php-fpm.ini`
   > **注意**：默认子进程配置文件为ini格式，可复制ini.sample文件修改。
3. 常用命令
    ```shell
    supervisorctl status              //查看所有进程的状态
    supervisorctl update              //配置文件修改后使用该命令加载新的配置
    supervisorctl reload              //重新启动配置中的所有程序
    supervisorctl stop 项目名          //停止项目
    supervisorctl start 项目名         //启动项目
    supervisorctl restart 项目名       //重启项目
    ```
   > 把`项目名`换成`all`可以管理配置中的所有进程，直接输入`supervisorctl`进入`supervisorctl`的shell交互界面，此时上面的命令不带`supervisorctl`可直接使用
4. [部分配置文件说明](readme/supervisor.md)

