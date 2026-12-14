# MySQL 容器问题说明

## 1 容器挂载路径权限问题
需要给 `./MySQL版本/logs` 文件夹赋予权限
```shell
chmod -R 777 ./8/logs
chmod -R 777 ./9/logs
chmod -R 777 ./26/logs
```
重启即可

## 2 mysql 密码问题
当前 MySQL 容器提供两个账户：`root` 账户默认只允许在容器内部访问，`admin` 开发账户在首次初始化时自动获得全库权限。
```dotenv
# +--------------+
# mysql Related Configuration
# +--------------+
MYSQL_ROOT_PASSWORD=root
MYSQL_ROOT_HOST=localhost
MYSQL_USER=admin
MYSQL_PASSWORD=admin
```
打开 `./MySQL版本/.env` 文件 修改即可
- `MYSQL_ROOT_PASSWORD` 默认账户 `root` 对应的密码
- `MYSQL_ROOT_HOST` 默认账户 `root` 对应的访问权限
- `MYSQL_USER` 新建账户 `admin` 用户名
- `MYSQL_PASSWORD` 新建账户 `admin` 对应的密码

## 3 权限与初始化
MySQL 8、9、26 均使用官方入口脚本完成初始化：

- `scripts/01-user-grants.sh`：构建时通过 `COPY` 写入镜像内的 `/docker-entrypoint-initdb.d/01-user-grants.sh`，为 `MYSQL_USER` 指定的开发账户授予全库权限。
- Dockerfile 在同一构建层安装 `dos2unix`、将脚本的 CRLF 换行符转换为 LF 并移除 UTF-8 BOM，再设置执行权限，随后卸载转换工具并清理包缓存。
- Compose 不再挂载授权脚本或初始化目录，避免覆盖镜像中已经转换的脚本。`scripts/` 中的其他脚本不会自动复制或执行。

仓库的 `.gitattributes` 将 `.sh` 文件及无后缀的 `docker-entrypoint` 文件固定为 LF；构建时的转换也能处理检出后被编辑器重新保存为 CRLF 的授权脚本。

修改授权脚本后，需要重新构建对应镜像并重建容器。初始化脚本仅在数据目录尚未初始化时执行，已有数据库不会因重建镜像、重启容器或修改 `.env` 自动更新账户、密码和权限。

如需修改权限，对照下面命令修改
```sql
-- privileges：用户的操作权限，如SELECT，INSERT，UPDATE等，如果要授予所的权限则使用ALL
-- database_name：数据库名
-- table_name：表名，如果要授予该用户对所有数据库和表的相应操作权限则可用*表示，如*.*
GRANT privileges ON database_name.table_name TO 'username'@'host';

-- 例子：
GRANT SELECT,INSERT ON test.user TO 'admin'@'%';
GRANT ALL ON *.* TO 'admin'@'%';
GRANT ALL ON test.* TO 'admin'@'%';

-- 刷新权限
FLUSH PRIVILEGES; 
```
## 4 windows 下文件权限导致 mysql 配置文件不生效导致 php7.2 和 php7.3 连接 mysql 密码问题
1、配置文件权限问题：成功创建容器进入容器修改配置文件权限及用户和用户组 `chown -R mysql:mysql /etc/mysql`, `chown -R 755 /etc/mysql`， 重启 mysql 容器  
2、连接问题：原因是因为 在 MySQL 8.0 及更高版本中，默认的认证插件从 mysql_native_password 更改为 caching_sha2_password。如果你的 MySQL 服务器不再使用 mysql_native_password 插件，php7.3 及低版本中可能会因为不支持 caching_sha2_password 而无法连接数据库。  
解决办法：修改密码；例如`ALTER USER 'admin'@'%' IDENTIFIED WITH mysql_native_password BY 'admin';`
> 注意: mysql_native_password 服务端插件从 9.0 起已移除。[官方说明](https://dev.mysql.com/doc/mysql-security-excerpt/8.0/en/native-pluggable-authentication.html)
