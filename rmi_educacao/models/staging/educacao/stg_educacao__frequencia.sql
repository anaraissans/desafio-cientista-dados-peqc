select
    id_escola,
    to_hex(id_aluno) as id_aluno,
    id_turma,
    parse_date('%Y-%m-%d', data_inicio) as data_inicio,
    parse_date('%Y-%m-%d', data_fim) as data_fim,
    disciplina,
    frequencia
from {{ source('educacao_raw', 'frequencia') }}
where id_aluno is not null
  and data_inicio is not null
  and data_fim is not null