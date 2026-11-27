FROM node:26-slim

LABEL maintainer="andycrusoe@gmail.com"
LABEL repository="https://github.com/appotry/docker-hexo"
LABEL homepage="https://blog.17lai.site"

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

ENV HEXO_SERVER_PORT=4000 \
    GIT_USER="appotry" \
    GIT_EMAIL="andycrusoe@gmail.com" \
    LANG=zh_CN.UTF-8 \
    LANGUAGE=zh_CN:zh \
    LC_ALL=zh_CN.UTF-8 \
    NPM_CONFIG_REGISTRY=https://registry.npmmirror.com \
    NPM_CONFIG_FUND=false \
    NPM_CONFIG_UPDATE_NOTIFIER=false

ARG DEBIAN_FRONTEND=noninteractive

# 安装运行时依赖，并校验 GitHub CLI APT 源的主密钥指纹后再信任该源。
# build-essential/autotools 保留：entrypoint.sh 会在运行时执行 cnpm install，
# 用户插件可能通过 node-gyp 编译原生模块。
# 所有清理都放在同一层，避免缓存残留在镜像层中。
RUN set -eux; \
    apt-get update; \
    apt-get install -y --no-install-recommends curl ca-certificates gpg; \
    curl -fsSL --retry 3 --retry-delay 2 --connect-timeout 15 \
        -o /tmp/githubcli-archive-keyring.gpg \
        https://cli.github.com/packages/githubcli-archive-keyring.gpg; \
    fpr="$(gpg --show-keys --with-colons /tmp/githubcli-archive-keyring.gpg \
        | awk -F: '/^fpr:/{print $10; exit}')"; \
    [ "$fpr" = "2C6106201985B60E6C7AC87323F3D4EA75716059" ]; \
    install -D -m 0644 /tmp/githubcli-archive-keyring.gpg \
        /usr/share/keyrings/githubcli-archive-keyring.gpg; \
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" \
        > /etc/apt/sources.list.d/github-cli.list; \
    apt-get update; \
    apt-get install -y --no-install-recommends \
        git git-lfs vim net-tools lsof procps locales \
        openssl openssh-client jq wget dos2unix build-essential autoconf automake \
        gettext libtool pkg-config libpng-dev gnupg2 \
        gh; \
    sed -i '/zh_CN.UTF-8/s/^# //' /etc/locale.gen; \
    locale-gen zh_CN.UTF-8; \
    update-locale LANG=zh_CN.UTF-8; \
    npm install -g --no-audit --no-fund \
        gulp pm2 nrm npm-check hexo-cli cnpm; \
    npm cache clean --force; \
    rm -rf \
        /root/.npm /root/.cache /root/.cnpm /root/.npminstall_tarball /root/.node-gyp /root/.gnupg \
        /usr/share/man /usr/share/info \
        /var/lib/apt/lists/* /var/cache/apt/* /tmp/* /var/tmp/*

RUN echo 'hexo' > /etc/hostname && \
    echo 'export PS1="\[\e[37;40m\][\[\e[32;40m\]\u\[\e[37;40m\]@\h \[\e[36;40m\]\w\[\e[0m\]]\\$ "' >> /etc/profile && \
    echo "alias ll='ls -laFh'" >> /etc/profile && \
    echo "alias ls='/bin/ls -F --color=auto'" >> /etc/profile && \
    echo "欢迎使用Hexo Docker 开源集成开发环境"  >> /etc/motd && \
    echo "Github: https://github.com/appotry/docker-hexo"  >> /etc/motd && \
    echo "Dockerhub: https://hub.docker.com/r/bloodstar/hexo"  >> /etc/motd && \
    echo "作者使用教程： https://blog.17lai.site/posts/40300608"  >> /etc/motd && \
    echo "祝您使用愉快！"  >> /etc/motd

WORKDIR /app

EXPOSE ${HEXO_SERVER_PORT}

HEALTHCHECK --interval=30s --timeout=10s --start-period=30s --retries=3 \
  CMD curl -fsS --max-time 5 -o /dev/null http://127.0.0.1:${HEXO_SERVER_PORT}/ || exit 1

COPY entrypoint.sh /entrypoint.sh
COPY userRun.sh /userRun.sh
COPY hexo_run.js /hexo_run.js

RUN chmod 755 /entrypoint.sh /userRun.sh && chmod 644 /hexo_run.js

ENTRYPOINT ["/entrypoint.sh"]
