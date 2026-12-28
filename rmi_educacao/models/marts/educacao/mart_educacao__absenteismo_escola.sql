/*
  Responde: em cada escola e bimestre, qual a parcela de alunos com frequencia < 75%?
  Grain: id_escola x ano_letivo x bimestre.
  Fonte: int_educacao__aluno_frequencia_bimestre.
*/

with frequencia_bimestre as (

    select * from {{ ref('int_educacao__aluno_frequencia_bimestre') }}

),

por_escola_bimestre as (

    select
        id_escola,
        coalesce(ano_letivo, 2000) as ano_letivo,
        bimestre,
        count(*) as total_linhas_aluno_turma_bimestre,
        count(distinct id_aluno) as total_alunos_com_frequencia,
        count(distinct if(flag_frequencia_abaixo_75, id_aluno, null))
            as total_alunos_frequencia_abaixo_75,
        safe_divide(
            count(distinct if(flag_frequencia_abaixo_75, id_aluno, null)),
            count(distinct id_aluno)
        ) * 100 as pct_alunos_frequencia_abaixo_75
    from frequencia_bimestre
    group by 1, 2, 3

),

final as (

    select
        por_escola_bimestre.id_escola,
        escola.bairro as bairro_escola_hash,
        por_escola_bimestre.ano_letivo,
        por_escola_bimestre.bimestre,
        por_escola_bimestre.total_alunos_com_frequencia,
        por_escola_bimestre.total_alunos_frequencia_abaixo_75,
        por_escola_bimestre.pct_alunos_frequencia_abaixo_75,
        por_escola_bimestre.total_linhas_aluno_turma_bimestre
    from por_escola_bimestre
    left join {{ ref('stg_educacao__escola') }} as escola
        on por_escola_bimestre.id_escola = escola.id_escola

)

select * from final