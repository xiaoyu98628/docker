# 指定基于 mysql:26 创建
FROM mysql:26

# 镜像元数据
LABEL maintainer="XiaoYu <1765841705@qq.com>" \
    version="26" \
    description="MySQL 26 development environment with custom configuration and user initialization"

ARG TZ

# 修改时间
RUN if [ -n "${TZ}" ]; then ln -sf "/usr/share/zoneinfo/${TZ}" /etc/localtime && echo "${TZ}" > /etc/timezone; fi

# 将授权脚本写入镜像，构建时兼容 Windows 的 CRLF 换行符
COPY ./scripts/01-user-grants.sh /docker-entrypoint-initdb.d/01-user-grants.sh
RUN microdnf install -y dos2unix \
    && dos2unix /docker-entrypoint-initdb.d/01-user-grants.sh \
    && chmod 755 /docker-entrypoint-initdb.d/01-user-grants.sh \
    && microdnf remove -y dos2unix \
    && microdnf clean all

CMD ["mysqld"]
