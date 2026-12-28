-- Alunos abaixo de 75% nao podem exceder o total de alunos com frequencia na escola/bimestre.
select
    id_escola,
    ano_letivo,
    bimestre,
    total_alunos_com_frequencia,
    total_alunos_frequencia_abaixo_75
from {{ ref('mart_educacao__absenteismo_escola') }}
where total_alunos_frequencia_abaixo_75 > total_alunos_com_frequencia