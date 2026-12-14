# 指定基于 mysql:26 创建
FROM mysql:26

# 镜像元数据
LABEL maintainer="XiaoYu <1765841705@qq.com>" \
    version="26" \
    description="MySQL 26 development environment with custom configuration and user initialization"

ARG TZ

# 修改时间
RUN if [ -n "${TZ}" ]; then ln -sf "/usr/share/zoneinfo/${TZ}" /etc/localtime && echo "${TZ}" > /etc/timezone; fi

CMD ["mysqld"]
