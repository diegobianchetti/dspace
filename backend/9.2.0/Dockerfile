# dspace — Backend DSpace 9.2.0
# Build multi-stage: Maven + Ant + runtime JDK
# Baseado no Dockerfile oficial do projeto DSpace com customizações
# para produção: GeoIP, timezone America/Sao_Paulo e tuning de JVM.
#
# O source do DSpace deve estar disponível no contexto de build.
# Use o Makefile na raiz do repo para buildar:
#   make build-backend DSPACE_SRC=/path/to/DSpace
#
# Referência: https://github.com/DSpace/DSpace

ARG JDK_VERSION=17
ARG DSPACE_VERSION=dspace-9_x
ARG DOCKER_REGISTRY=docker.io

# Stage 1 — Build Maven
FROM ${DOCKER_REGISTRY}/dspace/dspace-dependencies:${DSPACE_VERSION} AS build
ARG TARGET_DIR=dspace-installer
WORKDIR /app

# A imagem base pode já executar como 'dspace'; voltamos para root
# apenas para criar/chown os diretórios de build.
USER root
RUN mkdir /install \
    && chown -Rv dspace: /install \
    && chown -Rv dspace: /app
USER dspace

ADD --chown=dspace . /app/
ENV MAVEN_FLAGS="-P-prod-environment -Denforcer.skip=true -Dcheckstyle.skip=true -Dlicense.skip=true -Dxml.skip=true"
RUN mvn --no-transfer-progress package ${MAVEN_FLAGS} && \
    mv /app/dspace/target/${TARGET_DIR}/* /install && \
    mvn clean
RUN rm -rf /install/webapps/server/

# Stage 2 — Deploy Ant
FROM docker.io/eclipse-temurin:${JDK_VERSION} AS ant_build
ARG TARGET_DIR=dspace-installer
COPY --from=build /install /dspace-src
WORKDIR /dspace-src
ENV ANT_VERSION=1.10.13
ENV ANT_HOME=/tmp/ant-$ANT_VERSION
ENV PATH=$ANT_HOME/bin:$PATH
ARG DEBIAN_FRONTEND=noninteractive
RUN apt-get update && \
    apt install -y software-properties-common && \
    add-apt-repository ppa:maxmind/ppa && \
    apt install -y geoipupdate
RUN mkdir $ANT_HOME && \
    curl --silent --show-error --location --fail --retry 5 \
      --output /tmp/apache-ant.tar.gz \
      https://archive.apache.org/dist/ant/binaries/apache-ant-${ANT_VERSION}-bin.tar.gz && \
    tar -zx --strip-components=1 -f /tmp/apache-ant.tar.gz -C $ANT_HOME && \
    rm /tmp/apache-ant.tar.gz
RUN ant init_installation update_configs update_code update_webapps

# Stage 3 — Runtime
FROM docker.io/eclipse-temurin:${JDK_VERSION}
LABEL maintainer="diego@oogway.com.br"
LABEL description="DSpace 9.2.0 backend — runtime com GeoIP e JVM tunada para produção"
ENV TZ="America/Sao_Paulo"
RUN ln -snf /usr/share/zoneinfo/$TZ /etc/localtime && \
    echo "$TZ" > /etc/timezone
COPY --from=ant_build /usr/bin/geoipupdate /usr/bin/geoipupdate
ENV DSPACE_INSTALL=/dspace
COPY --from=ant_build /dspace $DSPACE_INSTALL
WORKDIR $DSPACE_INSTALL
RUN apt-get update \
    && apt-get install -y --no-install-recommends host \
    && apt-get purge -y --auto-remove \
    && rm -rf /var/lib/apt/lists/*
EXPOSE 8080 8000
ENV JAVA_OPTS="-XX:+UseG1GC -XX:MaxGCPauseMillis=500 -Xms512M -Xmx1512M -Dfile.encoding=UTF-8"
ENTRYPOINT ["java", "-jar", "webapps/server-boot.jar", "--dspace.dir=$DSPACE_INSTALL"]
