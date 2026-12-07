-- Correcao de seguranca 07/12/2026
-- Antes: qualquer usuario logado (inclusive alunos dos Desafios) lia e alterava o financeiro.
-- Depois: so quem esta na tabela colaboradores (ativo = true) acessa as tabelas do painel.
-- Alunos continuam usando Desafios e English Hub normalmente (tabelas ts_* e do English Hub nao mudam).

begin;

-- 1. Funcao "e da equipe?" (le colaboradores ignorando RLS, so pelo e-mail do login)
create or replace function public.is_equipe()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.colaboradores c
    where lower(c.email) = lower(coalesce(auth.jwt() ->> 'email', ''))
      and coalesce(c.ativo, false)
  );
$$;
revoke all on function public.is_equipe() from public, anon;
grant execute on function public.is_equipe() to authenticated;

-- 2. Remove regras antigas abertas
drop policy if exists app_config_all on public.app_config;
drop policy if exists app_config_select on public.app_config;
drop policy if exists "auth read categorias" on public.categorias;
drop policy if exists "auth write categorias" on public.categorias;
drop policy if exists colaboradores_delete on public.colaboradores;
drop policy if exists colaboradores_insert on public.colaboradores;
drop policy if exists colaboradores_select on public.colaboradores;
drop policy if exists colaboradores_update on public.colaboradores;
drop policy if exists auth_users_comissoes on public.comissoes;
drop policy if exists auth_crm_adormecidos on public.crm_adormecidos;
drop policy if exists auth_crm_alunos on public.crm_alunos;
drop policy if exists auth_crm_leads on public.crm_leads;
drop policy if exists auth_crm_parcelas on public.crm_parcelas;
drop policy if exists allow_all_authenticated on public.equipe_aniversarios;
drop policy if exists "auth read fechamentos" on public.fechamentos;
drop policy if exists "auth write fechamentos" on public.fechamentos;
drop policy if exists "auth read historico" on public.historico_importacoes;
drop policy if exists "auth write historico" on public.historico_importacoes;
drop policy if exists influenciadoras_auth on public.influenciadoras;
drop policy if exists "auth read lancamentos" on public.lancamentos;
drop policy if exists "auth write lancamentos" on public.lancamentos;
drop policy if exists leads_adormecidos_all on public.leads_adormecidos;
drop policy if exists auth_leads_jay on public.leads_jay;
drop policy if exists allow_auth_pagamentos on public.pagamentos;
drop policy if exists "auth read pendentes" on public.pendentes;
drop policy if exists "auth write pendentes" on public.pendentes;
drop policy if exists allow_all_cronograma on public.posts_cronograma;
drop policy if exists allow_all_registro on public.posts_registro;
drop policy if exists "allow all relatorio_diario" on public.relatorio_diario;
drop policy if exists "allow delete relatorio_diario" on public.relatorio_diario;
drop policy if exists rel_insert on public.relatorio_diario;
drop policy if exists rel_select on public.relatorio_diario;
drop policy if exists rel_update on public.relatorio_diario;
drop policy if exists public_delete on public.sant_club_registrations;
drop policy if exists public_select on public.sant_club_registrations;
drop policy if exists allow_auth_vendas on public.vendas;
drop policy if exists vendedoras_auth on public.vendedoras;

-- 3. Tabela aniversarios estava sem protecao nenhuma
alter table public.aniversarios enable row level security;

-- 4. Regra nova: so a equipe, em todas as tabelas do painel
do $$
declare t text;
begin
  foreach t in array array[
    'app_config','categorias','colaboradores','comissoes',
    'crm_adormecidos','crm_alunos','crm_leads','crm_parcelas',
    'equipe_aniversarios','fechamentos','historico_importacoes','influenciadoras',
    'lancamentos','leads_adormecidos','pagamentos','pendentes',
    'posts_cronograma','posts_registro','relatorio_diario','vendas','vendedoras',
    'aniversarios','sant_club_registrations','leads_formulario'
  ] loop
    execute format(
      'create policy equipe_total on public.%I for all to authenticated using (public.is_equipe()) with check (public.is_equipe())', t);
  end loop;
end $$;

-- 5. Excecoes necessarias para o painel funcionar
-- 5a. No login, cada pessoa le so a propria linha em colaboradores (para o painel saber se e equipe)
create policy colaboradores_self_select on public.colaboradores
  for select to authenticated
  using (lower(email) = lower(coalesce(auth.jwt() ->> 'email', '')));

-- 5b. Influenciadora logada le so o proprio cadastro
create policy influenciadoras_self_select on public.influenciadoras
  for select to authenticated
  using (email is not null and lower(email) = lower(coalesce(auth.jwt() ->> 'email', '')));

-- 5c. Jay Call: continua para usuarios logados, exceto alunos dos Desafios
create policy leads_jay_nao_aluno on public.leads_jay
  for all to authenticated
  using (not exists (select 1 from public.ts_alunos a where a.user_id = auth.uid() and not coalesce(a.is_admin, false)))
  with check (not exists (select 1 from public.ts_alunos a where a.user_id = auth.uid() and not coalesce(a.is_admin, false)));

-- Mantidas sem alteracao: cadastro publico de influenciadora pendente,
-- inscricao publica no Sant Club e envio publico do formulario de consultoria.

commit;
