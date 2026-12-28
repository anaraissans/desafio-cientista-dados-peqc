select
    to_hex(id_aluno) as id_aluno,
    id_turma,
    frequencia,
    safe_cast(bimestre as int64) as bimestre,
    disciplina_1,
    disciplina_2,
    disciplina_3,
    disciplina_4
from {{ source('educacao_raw', 'avaliacao') }}
where id_aluno is not null