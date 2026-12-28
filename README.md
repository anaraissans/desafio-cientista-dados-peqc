# Desafio técnico — Cientista de Dados (RMI / Educação)

Entrega do [desafio de dados da educação (RMI)](https://github.com/prefeitura-rio/desafio-cientista-dados-peqc): modelagem em **dbt** no **BigQuery**, com foco em **absenteísmo** (frequência escolar abaixo de **75%**), testes de qualidade e um notebook de exploração.

Os dados do case são **anonimizados e sintéticos**. O objetivo aqui é mostrar raciocínio analítico, pipeline reproduzível e documentação honesta sobre limitações — não afirmar conclusões sobre a rede real do Rio.

---

## O que está pronto

| Entrega | Onde |
|--------|------|
| Camada raw no BQ + profiling | Seção [Dados e premissas](#dados-e-premissas) |
| Pipeline dbt (staging → intermediate → mart) | Pasta [`rmi_educacao/`](rmi_educacao/) |
| **`dbt build` 40/40** (7 models, 33 testes) | `dbt_utils`, `dbt_expectations`, 2 testes singulares |
| Mart `mart_educacao__absenteismo_escola` | Dataset `educacao_marts` |
| Notebook EDA + síntese analítica | [`rmi_educacao/notebooks/eda.ipynb`](rmi_educacao/notebooks/eda.ipynb) |
| Ambiente Python | [`requirements.txt`](requirements.txt) |

**Pendente de entrega processual:** push final do fork e envio conforme o e-mail do processo seletivo.

---

## Resumo em uma página

**Pergunta:** onde e quando a rede concentra alunos com frequência bimestral **&lt; 75%**?

**Resposta operacional:** mart por **escola × ano letivo × bimestre**, com `%` de alunos distintos abaixo do limiar.

**Decisão central (depois do profiling):** o indicador usa **`avaliacao.frequencia`** (bimestral). Na tabela `frequencia` detalhada (disciplina/mês), neste dataset **não há** linhas abaixo de 75% — ela serve para contexto e evoluções futuras, não para o mart principal. Ver [issue #3](https://github.com/prefeitura-rio/desafio-cientista-dados-peqc/issues/3) do repositório original.

**Geografia:** não existe `regiao` no raw de `escola`. A agregação é por **`id_escola`** e **hash de bairro**; no EDA, bairro-hash funciona como proxy territorial anonimizado.

**Nomes dos models:** `stg_educacao__*`, `int_educacao__*`, `mart_educacao__*`.

---

## Reproduzir o projeto (ordem sugerida)

1. **Python:** venv na pasta pai do fork (ex.: `teste-ds`), instalar [`requirements.txt`](requirements.txt).
2. **GCP:** projeto BigQuery, `gcloud auth application-default login`, carregar Parquets em `educacao_raw` (comandos abaixo).
3. **Profile dbt:** copiar [`profiles.yml.example`](profiles.yml.example) ou apontar `DBT_PROFILES_DIR` para o seu `profiles.yml` (projeto `rmi-education-analytics`, location `US`).
4. **dbt** (sempre dentro de `rmi_educacao/`):

```powershell
cd c:\caminho\para\teste-ds
.\.venv\Scripts\Activate.ps1
$env:DBT_PROFILES_DIR = "c:\caminho\para\teste-ds\.dbt"
$env:GOOGLE_CLOUD_PROJECT = "rmi-education-analytics"
cd desafio-rmi-ds\desafio-cientista-dados-peqc\rmi_educacao

dbt deps
dbt debug
dbt build
```

Última validação local: **`dbt build`** ~41s, **40/40 PASS** (6 views + 1 tabela + 33 testes).

5. **EDA (opcional):** abrir [`eda.ipynb`](rmi_educacao/notebooks/eda.ipynb) com o kernel do **`.venv`** (`Python (teste-ds .venv)`). `DATA_SOURCE = "local"` usa Parquets em `desafio-rmi-ds/data/`; `"bigquery"` lê o raw/mart via `pandas_gbq` (precisa de `pip install pandas-gbq` no mesmo venv).

---

## Arquitetura dbt (implementada)

```mermaid
flowchart LR
  subgraph raw [educacao_raw]
    r_aluno[aluno]
    r_escola[escola]
    r_turma[turma]
    r_freq[frequencia]
    r_aval[avaliacao]
  end
  subgraph staging [educacao_staging views]
    s_aluno[stg_educacao__aluno]
    s_escola[stg_educacao__escola]
    s_turma[stg_educacao__turma]
    s_freq[stg_educacao__frequencia]
    s_aval[stg_educacao__avaliacao]
  end
  subgraph intermediate [educacao_intermediate]
    int_bim[int_educacao__aluno_frequencia_bimestre]
  end
  subgraph marts [educacao_marts]
    mart[mart_educacao__absenteismo_escola table]
  end
  r_aluno --> s_aluno
  r_escola --> s_escola
  r_turma --> s_turma
  r_freq --> s_freq
  r_aval --> s_aval
  s_aval --> int_bim
  s_aluno --> int_bim
  s_turma --> int_bim
  s_freq --> int_bim
  s_escola --> mart
  int_bim --> mart
```

| Camada | Objeto | Papel |
|--------|--------|--------|
| Staging | 5 views | `TO_HEX(id_aluno)`, datas, cast de `bimestre`, sources documentados |
| Intermediate | `int_educacao__aluno_frequencia_bimestre` | Grain aluno×turma×bimestre; dedupe de `avaliacao` (menor `frequencia` em conflito); `id_escola` via vínculo em `frequencia` + fallback por aluno |
| Mart | `mart_educacao__absenteismo_escola` | `%` alunos &lt; 75% por escola/bimestre |

Macro [`generate_schema_name`](rmi_educacao/macros/generate_schema_name.sql) mapeia cada camada ao dataset (`educacao_staging`, `educacao_intermediate`, `educacao_marts`).

**Pacotes:** [`packages.yml`](rmi_educacao/packages.yml) — `dbt_utils` (unicidade do grain), `dbt_expectations` (faixas 0–100). Rodar `dbt deps` antes do build.

**Testes:** genéricos nos `schema.yml`, mais dois singulares no mart (`tests/`). Detalhes nas descrições dos YAMLs em `models/`.

---

## Dados e premissas

Profiling em `educacao_raw` após `bq load` dos Parquets ([GCS `case_vagas/rmi`](https://console.cloud.google.com/storage/browser/case_vagas/rmi) ou cópia local em `desafio-rmi-ds/data/` — não versionada).

### Volumes (referência)

| Tabela | Linhas |
|--------|--------|
| aluno | 97.044 |
| turma | 97.044 |
| escola | 1.558 |
| frequencia | 2.727.684 |
| avaliacao | 221.687 |

### O que mudou no caminho para o dbt

| Achado | Tratamento na solução |
|--------|----------------|
| `id_aluno` como **BYTES** no BQ | `TO_HEX` no staging |
| `avaliacao.bimestre` como STRING | `SAFE_CAST` para inteiro |
| Duplicatas em `avaliacao` no grain bimestral | Dedupe no intermediate (pior frequência) |
| `frequencia` detalhada sempre alta (~97% min) | Mart de absenteísmo em **`avaliacao`** |
| Sem `regiao` em `escola` | Mart e EDA por escola / bairro hash |
| Integridade raw | 0 órfãos frequência→aluno/escola, turma→aluno |

### Duas frequências, dois papéis

- **`frequencia`:** disciplina e período; útil para série temporal no notebook; **0** linhas &lt; 75% aqui.
- **`avaliacao.frequencia`:** bimestral; **~19,3k** linhas &lt; 75% — base do indicador do edital.

---

## Resultados do mart

Consulta para escolas com algum absenteísmo:

```sql
SELECT
  id_escola,
  bimestre,
  total_alunos_com_frequencia,
  total_alunos_frequencia_abaixo_75,
  pct_alunos_frequencia_abaixo_75
FROM `rmi-education-analytics.educacao_marts.mart_educacao__absenteismo_escola`
WHERE pct_alunos_frequencia_abaixo_75 > 0
ORDER BY pct_alunos_frequencia_abaixo_75 DESC
LIMIT 10;
```

Números ilustrativos pós-`dbt build` (dataset sintético):

| Métrica | Ordem de grandeza |
|---------|-------------------|
| Células no mart (escola × ano × bimestre) | ~2,1 mil |
| Média de `%` abaixo de 75% nas células | ~8,6% |
| Pico em uma célula (exemplo) | 50% (poucos alunos na escola) |

No notebook, a réplica pandas do mart foi comparada ao BigQuery com **diferença zero** no percentual quando `DATA_SOURCE = "bigquery"`.

---

## EDA — o que o notebook fecha

Arquivo: [`rmi_educacao/notebooks/eda.ipynb`](rmi_educacao/notebooks/eda.ipynb) (seções 1–11).

Além de volume, nulos e integridade, a última parte resume:

- **Rede:** ~**8,8%** dos registros bimestrais de avaliação abaixo de 75%; quem está abaixo do corte tende a ter **notas bem menores** que quem está acima.
- **Bairro (hash da escola):** ranking de áreas com maior `%` de alunos afetados (com filtro de volume mínimo).
- **Faixa etária:** a faixa **0–5** concentra o maior `%` abaixo de 75%, mas **sem notas** no dado (NaN) — a leitura ali é pela frequência, não pela média de disciplinas.
- **Conclusão final** na última célula: regra de negócio, território, perfil etário e encaixe com o pipeline dbt.

Isso complementa o mart SQL; não substitui os testes automatizados do dbt.

---

## Infraestrutura e carga raw

### Projeto GCP (exemplo desta solução)

| Item | Valor |
|------|--------|
| Projeto | `rmi-education-analytics` |
| Location | `US` |
| Datasets | `educacao_raw`, `educacao_staging`, `educacao_intermediate`, `educacao_marts` |

```powershell
gcloud config set project rmi-education-analytics
gcloud auth application-default login
```

Criar datasets (se ainda não existirem):

```powershell
$GCLOUD = "C:\Users\<usuario>\AppData\Local\Google\Cloud SDK\google-cloud-sdk\bin"
$PROJECT = "rmi-education-analytics"
$LOCATION = "US"

& "$GCLOUD\bq.cmd" mk --location=$LOCATION --dataset "${PROJECT}:educacao_raw"
# demais datasets: idem educacao_staging, educacao_intermediate, educacao_marts
```

### Load dos Parquets

Layout local típico:

```
desafio-rmi-ds/data/
├── rmi_aluno
├── rmi_escola
├── rmi_turma
├── rmi_frequencia
├── rmi_avaliacao
└── rmi_schema.yml
```

```powershell
cd c:\caminho\para\desafio-rmi-ds\data
$GCLOUD = "C:\Users\<usuario>\AppData\Local\Google\Cloud SDK\google-cloud-sdk\bin"

$loads = @(
  @{ file = "rmi_aluno";      table = "aluno" }
  @{ file = "rmi_escola";     table = "escola" }
  @{ file = "rmi_turma";      table = "turma" }
  @{ file = "rmi_frequencia"; table = "frequencia" }
  @{ file = "rmi_avaliacao";  table = "avaliacao" }
)

foreach ($item in $loads) {
  & "$GCLOUD\bq.cmd" load --source_format=PARQUET --autodetect `
    "rmi-education-analytics:educacao_raw.$($item.table)" ".\$($item.file)"
}
```

### Profile dbt

- Exemplo: [`profiles.yml.example`](profiles.yml.example) → `%USERPROFILE%\.dbt\profiles.yml`
- Ou `DBT_PROFILES_DIR` apontando para um diretório com profile `rmi_educacao` (`method: oauth`, `location: US`).

O projeto dbt **não** fica na raiz do fork: entre em **`rmi_educacao/`** antes de rodar `dbt`.

---

## Estrutura do repositório

```
desafio-cientista-dados-peqc/
├── README.md                 # este documento
├── requirements.txt
├── profiles.yml.example
└── rmi_educacao/
    ├── dbt_project.yml
    ├── packages.yml
    ├── models/staging|intermediate|marts/educacao/
    ├── tests/
    ├── macros/
    └── notebooks/eda.ipynb
```

---

## Anexo — queries de profiling

<details>
<summary><code>frequencia</code> e limiar 75%</summary>

```sql
SELECT
  COUNT(*) AS linhas,
  COUNT(DISTINCT TO_HEX(id_aluno)) AS alunos_distintos,
  MIN(frequencia) AS min_pct,
  APPROX_QUANTILES(frequencia, 100)[OFFSET(50)] AS mediana_pct,
  COUNTIF(frequencia < 75) AS abaixo_75_linhas
FROM `rmi-education-analytics.educacao_raw.frequencia`;
```

</details>

<details>
<summary><code>avaliacao.frequencia</code></summary>

```sql
SELECT
  MIN(frequencia) AS min_pct,
  MAX(frequencia) AS max_pct,
  COUNTIF(frequencia < 75) AS linhas_abaixo_75
FROM `rmi-education-analytics.educacao_raw.avaliacao`;
```

</details>

<details>
<summary>Órfãos (exemplo)</summary>

```sql
SELECT COUNT(*) AS freq_sem_aluno
FROM `rmi-education-analytics.educacao_raw.frequencia` f
LEFT JOIN `rmi-education-analytics.educacao_raw.aluno` a USING (id_aluno)
WHERE a.id_aluno IS NULL;
```

</details>

---

## Evoluções que ficaram de fora (de propósito)

A prioridade foi **um mart bem testado** em vez de vários indicadores rasos.

| Ideia | Por que não entrou agora |
|-------|---------------------------|
| `int_educacao__aluno_frequencia_periodo` | Extensão natural pós-case; grain disciplina/mês |
| Mart por região administrativa | Coluna inexistente no raw |
| CI com `dbt build` no fork | Melhoria rápida se o repositório virar referência contínua |

---

## Referências

- [Repositório oficial do desafio](https://github.com/prefeitura-rio/desafio-cientista-dados-peqc)
- [Dados no GCS](https://console.cloud.google.com/storage/browser/case_vagas/rmi)
- Metadados dos campos: `rmi_schema.yml` (pasta local `data/`)