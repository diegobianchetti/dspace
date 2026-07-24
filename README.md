# dspace

Imagens de container para DSpace 9.2.0 — backend Java, PostgreSQL customizado,
Solr com configsets pré-carregados e frontend Angular servido via PM2.
Publicadas no GitHub Container Registry e construídas via GitHub Actions em push de tag.

## Imagens

| Imagem | Registry | Descrição |
|--------|----------|-----------|
| `dspace` | `ghcr.io/diegobianchetti/dspace/dspace` | Backend Java — build Maven + Ant, runtime JDK 17 |
| `dspace-postgres` | `ghcr.io/diegobianchetti/dspace/dspace-postgres` | PostgreSQL 17 com locale pt_BR, pgcrypto e tuning dev/demo |
| `dspace-solr` | `ghcr.io/diegobianchetti/dspace/dspace-solr` | Solr 9.8.1 com os 4 configsets e cores do DSpace pré-criados |
| `dspace-angular` | `ghcr.io/diegobianchetti/dspace/dspace-angular` | Runtime Angular — Node 20 + PM2, serve o `dist/` via SSR |

## Pré-requisitos

| Requisito | Observação |
|-----------|------------|
| Docker ou Podman | Detectado automaticamente pelo Makefile |
| `make` | Para os targets de build |
| Source DSpace (`DSPACE_SRC`) | Necessário para `build-backend` e `build-solr` |
| `dist/` gerado (`ANGULAR_SRC`) | Necessário para `build-angular` — `ng build --configuration production` |

Para `build-solr`, os configsets são copiados de `DSPACE_SRC/dspace/solr/`
para `solr/9.8.1/configsets/` antes do `docker build`.
Em CI, os configsets devem estar commitados antes da criação da tag.

### Variáveis de ambiente do PostgreSQL

A imagem `dspace-postgres` não hardcoded senhas no Dockerfile. Em produção,
passe `POSTGRES_DSPACE_PASSWORD` no runtime:

```bash
docker run -e POSTGRES_DSPACE_PASSWORD=senha_segura ... ghcr.io/diegobianchetti/dspace/dspace-postgres:9.2.0
```

Se a variável não for passada, o script initdb usa o fallback `dspace` apenas
para demo/lab. Nunca use o fallback em produção.

## Estrutura

```
dspace/
├── Makefile                          # targets: build-all, push-all, clean
├── .github/
│   └── workflows/
│       └── build.yml                 # dispara em push de tag v*
├── backend/
│   └── 9.2.0/
│       ├── Dockerfile                # multi-stage: Maven → Ant → JDK runtime
│       └── dspace/config/
│           ├── local.cfg.template
│           ├── local.dev.cfg
│           ├── log4j2.xml            # logging com rotação diária, 30 dias
│           └── modules/
│               ├── authentication-password.cfg
│               └── usage-statistics.cfg
├── db/
│   └── postgres-17/
│       ├── Dockerfile
│       ├── custom-postgresql.conf    # tuning dev/demo: max_connections, log
│       └── initdb/
│           └── 01-init-dspace.sh    # cria user, db dspace, pgcrypto
├── solr/
│   └── 9.8.1/
│       ├── Dockerfile
│       ├── configsets/               # populado pelo make build-solr
│       └── docker-initdb/
│           └── 01-create-cores.sh   # cria os 4 cores no primeiro start
└── angular/
    └── runtime/
        ├── Dockerfile                # runtime-only: empacota o dist/ pré-gerado
        ├── config/
        │   ├── config.dev.yml
        │   └── config.prod.yml.template  # placeholders: UI_HOST, REST_HOST
        └── docker/
            ├── dspace-ui.json        # ecosystem PM2
            └── entrypoint.sh         # envsubst + pm2-runtime
```

## Build local

```bash
git clone https://github.com/diegobianchetti/dspace.git
cd dspace

# Build de todas as imagens com tag 'dev'
make build-all

# Tag de versão explícita
make build-all VERSION=9.2.0

# Build individual — exemplo: só o banco
make build-db VERSION=9.2.0

# Enviar para o registry
make push-all VERSION=9.2.0
```

Variáveis configuráveis via linha de comando:

| Variável | Default | Descrição |
|----------|---------|-----------|
| `VERSION` | `dev` | Tag das imagens geradas |
| `DSPACE_SRC` | `./dspace` | Source oficial do DSpace backend (clone da tag `dspace-9.2`) |
| `ANGULAR_SRC` | `./dspace-angular` | Source oficial do dspace-angular (clone da tag `dspace-9.2`) |
| `REGISTRY` | `ghcr.io/diegobianchetti/dspace` | Registry de destino |

## Sources externos

O repo não inclui o source do DSpace. Baixe os repositórios oficiais na raiz do projeto:

```bash
make fetch-sources
```

Ou manualmente:

```bash
git clone --depth 1 --branch dspace-9.2 https://github.com/DSpace/DSpace.git dspace
git clone --depth 1 --branch dspace-9.2 https://github.com/DSpace/dspace-angular.git dspace-angular
```

Para o frontend, gere o `dist/` antes do build da imagem:

```bash
cd dspace-angular
npm ci
npm run build:prod
```

Os diretórios `dspace/` e `dspace-angular/` são gitignored e nunca devem ser commitados.

## Decisões técnicas

### PostgreSQL Debian em vez de Alpine

Repositórios institucionais brasileiros exigem `LC_COLLATE` e `LC_CTYPE` configurados como
`pt_BR.UTF-8` para ordenação e comparação correta de strings em português. A imagem
`postgres:17` (Debian) inclui suporte a `localedef` com comportamento consistente entre
versões do kernel. A variante Alpine exige geração manual do locale e apresenta
historicamente inconsistências de comportamento que não geram erro imediato — o
banco sobe normalmente, mas collations como `ORDER BY nome` retornam resultados incorretos.
Esse tipo de falha silenciosa é difícil de diagnosticar em produção.

### Angular como imagem de runtime puro

O `dist/` é gerado fora da imagem — no host via `ng build` ou em pipeline separado.
A imagem `dspace-angular` apenas empacota o bundle e o serve via PM2, sem cadeia de
build Node.js interna. Isso mantém separação clara entre responsabilidade de build e
de runtime, reduz o tamanho final da imagem e permite reutilizar o mesmo artefato
em múltiplos ambientes (dev, staging, produção) sem rebuild.

### Configsets Solr versionados na imagem

Os configsets do DSpace são copiados para dentro da imagem durante o `docker build`,
com permissões atribuídas ao usuário `solr` via `COPY --chown`. Os 4 cores
(`authority`, `oai`, `search`, `statistics`) são criados no primeiro start pelo script
em `docker-entrypoint-initdb.d/`, sem dependência de volume externo ou variáveis de
ambiente adicionais. A imagem é auto-suficiente: o comportamento em produção é
idêntico ao de desenvolvimento, e qualquer alteração de configset exige um rebuild
explícito — o que força rastreabilidade via tag de imagem.

### GitHub Actions com `fail-fast: false`

As 4 imagens são independentes entre si: falha no build do backend não tem relação
com o build do banco ou do Solr. Com `fail-fast: true` (o default), uma falha em
qualquer job da matrix cancela imediatamente os demais, impedindo que imagens
funcionais sejam publicadas. Desabilitar `fail-fast` garante que cada imagem seja
tentada de forma independente, e o status final do workflow reflete exatamente quais
imagens foram publicadas com sucesso — informação mais útil para diagnóstico do que
um cancelamento em massa.

## Licença

MIT
