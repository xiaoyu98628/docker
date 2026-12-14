# 指定基于 mysql:8 创建
FROM mysql:8

# 镜像元数据
LABEL maintainer="XiaoYu <1765841705@qq.com>" \
    version="8" \
    description="MySQL 8 development environment with custom configuration and user initialization"

ARG TZ

# 修改时间
RUN if [ -n "${TZ}" ]; then ln -sf "/usr/share/zoneinfo/${TZ}" /etc/localtime && echo "${TZ}" > /etc/timezone; fi

CMD ["mysqld"]
