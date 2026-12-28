select
    ano,
    id_turma,
    to_hex(id_aluno) as id_aluno
from {{ source('educacao_raw', 'turma') }}
where id_aluno is not null