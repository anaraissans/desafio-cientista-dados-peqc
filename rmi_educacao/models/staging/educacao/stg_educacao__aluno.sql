# id_aluno no raw é BYTES, to_hex(id_aluno) conveverte

select
    to_hex(id_aluno) as id_aluno,
    id_turma,
    faixa_etaria,
    bairro
from {{ source('educacao_raw', 'aluno') }}
where id_aluno is not null