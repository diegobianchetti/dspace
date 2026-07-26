# dspace — Solr 9.8.1 com configsets DSpace 9.2.0
#
# Os configsets do DSpace devem ser extraídos do source antes do build.
# O Makefile cuida disso automaticamente:
#   make build-solr DSPACE_SRC=/path/to/DSpace
#
# O diretório configsets/ deve conter os 4 configsets do DSpace:
#   configsets/authority/
#   configsets/oai/
#   configsets/search/
#   configsets/statistics/
#
# Os 4 cores são criados automaticamente no primeiro start do container
# pelo script /docker-entrypoint-initdb.d/01-create-cores.sh.

FROM docker.io/library/solr:9.8.1
LABEL maintainer="diego@oogway.com.br"
LABEL description="Solr 9.8.1 com configsets e cores do DSpace 9.2.0 pré-criados"

# Operações de cópia requerem root; voltamos para solr ao final
USER root

# --- Configsets ---
# Populados pelo Makefile a partir de $DSPACE_SRC antes do docker build.
# Cada subdiretório corresponde a um core do DSpace.
COPY --chown=solr:solr configsets/ /opt/solr/server/solr/configsets/

# --- JARs extras necessários para os configsets do DSpace ---
# Ex.: ICUFoldingFilterFactory exige lucene-analysis-icu + icu4j.
# A imagem oficial do Solr disponibiliza esses JARs em analysis-extras.
# Copiamos para o lib de cada configset para que o Solr carregue no classpath do core.
RUN for cs in /opt/solr/server/solr/configsets/*; do \
        mkdir -p "${cs}/lib" \
        && cp /opt/solr/modules/analysis-extras/lib/*.jar "${cs}/lib/" \
        && chown -R solr:solr "${cs}/lib"; \
    done

# --- Script de criação dos cores ---
# Executado uma única vez pelo entrypoint quando $SOLR_HOME está vazio.
# Usa `precreate-core` disponível no ambiente de initdb do Solr Docker.
COPY --chown=solr:solr docker-initdb/01-create-cores.sh \
     /docker-entrypoint-initdb.d/01-create-cores.sh
RUN chmod +x /docker-entrypoint-initdb.d/01-create-cores.sh

# Retorna ao usuário solr (padrão da imagem oficial)
USER solr

EXPOSE 8983
