-- PERFIL "PORTAL" (07/12/2026)
-- Quem tem role 'portal' (ex.: estagiarias) entra so na area da equipe do Portal do Aluno.
-- Nao ve nada do painel financeiro.

-- 1) Aceitar o novo perfil
alter table public.colaboradores drop constraint if exists colaboradores_role_check;
alter table public.colaboradores add constraint colaboradores_role_check
  check (role = any (array['admin','financeiro','crm','visualizador','portal']));

-- 2) Equipe do PAINEL: ativo e perfil diferente de 'portal'
create or replace function public.is_equipe()
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.colaboradores c
    where lower(c.email) = lower(coalesce(auth.jwt()->>'email',''))
      and coalesce(c.ativo,false)
      and coalesce(c.role,'') <> 'portal'
  );
$$;

-- 3) Equipe do PORTAL DO ALUNO: qualquer colaborador ativo (inclui 'portal')
create or replace function public.pa_is_equipe()
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.colaboradores c
    where lower(c.email) = lower(coalesce(auth.jwt()->>'email',''))
      and coalesce(c.ativo,false)
  );
$$;
revoke all on function public.pa_is_equipe() from public, anon;
grant execute on function public.pa_is_equipe() to authenticated;

-- 4) Tabelas pa_ passam a usar pa_is_equipe()
do $$
declare t text;
begin
  foreach t in array array['pa_alunos','pa_modelos','pa_periodizacoes','pa_registros','pa_volume','pa_metas','pa_marcos','pa_textos'] loop
    execute format('drop policy if exists equipe_total on public.%I', t);
    execute format('create policy equipe_total on public.%I for all to authenticated using (public.pa_is_equipe()) with check (public.pa_is_equipe())', t);
  end loop;
end $$;
