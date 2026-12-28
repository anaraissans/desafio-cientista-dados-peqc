/*
  Grain: 1 linha por aluno, turma e bimestre.
  Fonte principal: stg_educacao__avaliacao (percentual de frequencia bimestral).
  id_escola: frequencia por aluno-turma, com fallback por aluno quando turma diverge da avaliacao.
  Deduplica avaliacao no grain (aluno, turma, bimestre): em conflito, menor frequencia.
  Exclui linhas sem percentual de frequencia (null em avaliacao).
*/

with avaliacao_raw as (

    select * from {{ ref('stg_educacao__avaliacao') }}

),

avaliacao as (

    select * except (rn)
    from (
        select
            *,
            row_number() over (
                partition by id_aluno, id_turma, bimestre
                order by frequencia asc nulls last
            ) as rn
        from avaliacao_raw
    )
    where rn = 1

),

aluno as (

    select * from {{ ref('stg_educacao__aluno') }}

),

turma as (

    select * from {{ ref('stg_educacao__turma') }}

),

escola_por_vinculo as (

    select
        id_aluno,
        id_turma,
        max(id_escola) as id_escola
    from {{ ref('stg_educacao__frequencia') }}
    group by 1, 2

),

escola_por_aluno as (

    select
        id_aluno,
        max(id_escola) as id_escola
    from {{ ref('stg_educacao__frequencia') }}
    group by 1

),

enriched as (

    select
        avaliacao.id_aluno,
        avaliacao.id_turma,
        avaliacao.bimestre,
        turma.ano as ano_letivo,
        coalesce(
            escola_por_vinculo.id_escola,
            escola_por_aluno.id_escola
        ) as id_escola,
        aluno.faixa_etaria,
        aluno.bairro as bairro_aluno_hash,
        avaliacao.frequencia as percentual_frequencia_bimestre,
        avaliacao.frequencia < 75 as flag_frequencia_abaixo_75,
        avaliacao.disciplina_1 as nota_disciplina_1,
        avaliacao.disciplina_2 as nota_disciplina_2,
        avaliacao.disciplina_3 as nota_disciplina_3,
        avaliacao.disciplina_4 as nota_disciplina_4
    from avaliacao
    left join aluno
        on avaliacao.id_aluno = aluno.id_aluno
    left join turma
        on
            avaliacao.id_aluno = turma.id_aluno
            and avaliacao.id_turma = turma.id_turma
    left join escola_por_vinculo
        on
            avaliacao.id_aluno = escola_por_vinculo.id_aluno
            and avaliacao.id_turma = escola_por_vinculo.id_turma
    left join escola_por_aluno
        on avaliacao.id_aluno = escola_por_aluno.id_aluno

)

select * from enriched
where percentual_frequencia_bimestre is not null