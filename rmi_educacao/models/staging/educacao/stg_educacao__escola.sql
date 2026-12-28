select
    id_escola,
    bairro
from {{ source('educacao_raw', 'escola') }}
where id_escola is not null