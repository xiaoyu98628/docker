# 指定基于 mariadb:12 创建
FROM mariadb:12

# 镜像元数据
LABEL maintainer="XiaoYu <1765841705@qq.com>" \
    version="12" \
    description="MariaDB 12 development environment with binary logs and user initialization"

ARG TZ
ARG CONTAINER_PACKAGE_URL

# 修改时间
RUN if [ -n "${TZ}" ]; then ln -sf "/usr/share/zoneinfo/${TZ}" /etc/localtime && echo "${TZ}" > /etc/timezone; fi

# 修改 Ubuntu 软件包镜像源，兼容 AMD64 和 ARM64
RUN set -e; \
    if [ -n "${CONTAINER_PACKAGE_URL}" ]; then \
        for file in /etc/apt/sources.list /etc/apt/sources.list.d/ubuntu.sources; do \
            if [ -f "${file}" ]; then \
                sed -i -E "s#https?://(archive|security|ports)[.]ubuntu[.]com/#https://${CONTAINER_PACKAGE_URL}/#g" "${file}"; \
            fi; \
        done; \
    fi

# 保留官方 docker-entrypoint.sh，先由自定义入口准备日志目录
COPY ./scripts/docker-entrypoint.sh /usr/local/bin/mariadb-entrypoint.sh
COPY ./scripts/01-user-grants.sh /docker-entrypoint-initdb.d/01-user-grants.sh

# 将 Windows 换行符转换为 LF，并在同一层清理转换工具和包缓存
RUN apt-get update \
    && apt-get install -y --no-install-recommends dos2unix \
    && dos2unix /usr/local/bin/mariadb-entrypoint.sh /docker-entrypoint-initdb.d/01-user-grants.sh \
    && chmod 755 /usr/local/bin/mariadb-entrypoint.sh /docker-entrypoint-initdb.d/01-user-grants.sh \
    && apt-get purge -y dos2unix \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

ENTRYPOINT ["/usr/local/bin/mariadb-entrypoint.sh"]
CMD ["mariadbd"]
