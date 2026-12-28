-- Regra de negocio: percentual agregado deve estar no intervalo valido.
select
    id_escola,
    ano_letivo,
    bimestre,
    pct_alunos_frequencia_abaixo_75
from {{ ref('mart_educacao__absenteismo_escola') }}
where
    pct_alunos_frequencia_abaixo_75 < 0
    or pct_alunos_frequencia_abaixo_75 > 100