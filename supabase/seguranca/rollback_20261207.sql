-- BACKUP das regras de acesso (RLS) antes da correcao de 07/12/2026.
-- Para desfazer a correcao: rodar primeiro o bloco "desfazer" e depois estas linhas.
-- ATENCAO: estas regras antigas deixam o financeiro aberto para qualquer usuario logado.

-- desfazer
do $$ declare r record; begin
  for r in select policyname, tablename from pg_policies where schemaname='public' and policyname like 'equipe_%' loop
    execute format('drop policy %I on public.%I', r.policyname, r.tablename);
  end loop;
end $$;
drop policy if exists colaboradores_self_select on public.colaboradores;
drop policy if exists influenciadoras_self_select on public.influenciadoras;
drop policy if exists leads_jay_nao_aluno on public.leads_jay;
alter table public.aniversarios disable row level security;

create policy app_config_all on public.app_config as PERMISSIVE for ALL to authenticated using (true);
create policy app_config_select on public.app_config as PERMISSIVE for SELECT to authenticated using (true);
create policy "auth read categorias" on public.categorias as PERMISSIVE for SELECT to public using ((auth.role() = 'authenticated'::text));
create policy "auth write categorias" on public.categorias as PERMISSIVE for ALL to public using ((auth.role() = 'authenticated'::text));
create policy colaboradores_delete on public.colaboradores as PERMISSIVE for DELETE to authenticated using (true);
create policy colaboradores_insert on public.colaboradores as PERMISSIVE for INSERT to authenticated with check (true);
create policy colaboradores_select on public.colaboradores as PERMISSIVE for SELECT to authenticated using (true);
create policy colaboradores_update on public.colaboradores as PERMISSIVE for UPDATE to authenticated using (true);
create policy auth_users_comissoes on public.comissoes as PERMISSIVE for ALL to authenticated using (true) with check (true);
create policy auth_crm_adormecidos on public.crm_adormecidos as PERMISSIVE for ALL to public using ((auth.role() = 'authenticated'::text));
create policy auth_crm_alunos on public.crm_alunos as PERMISSIVE for ALL to public using ((auth.role() = 'authenticated'::text));
create policy auth_crm_leads on public.crm_leads as PERMISSIVE for ALL to public using ((auth.role() = 'authenticated'::text));
create policy auth_crm_parcelas on public.crm_parcelas as PERMISSIVE for ALL to public using ((auth.role() = 'authenticated'::text));
create policy allow_all_authenticated on public.equipe_aniversarios as PERMISSIVE for ALL to public using (true) with check (true);
create policy "auth read fechamentos" on public.fechamentos as PERMISSIVE for SELECT to public using ((auth.role() = 'authenticated'::text));
create policy "auth write fechamentos" on public.fechamentos as PERMISSIVE for ALL to public using ((auth.role() = 'authenticated'::text));
create policy "auth read historico" on public.historico_importacoes as PERMISSIVE for SELECT to public using ((auth.role() = 'authenticated'::text));
create policy "auth write historico" on public.historico_importacoes as PERMISSIVE for ALL to public using ((auth.role() = 'authenticated'::text));
create policy influenciadoras_auth on public.influenciadoras as PERMISSIVE for ALL to authenticated using (true) with check (true);
create policy "auth read lancamentos" on public.lancamentos as PERMISSIVE for SELECT to public using ((auth.role() = 'authenticated'::text));
create policy "auth write lancamentos" on public.lancamentos as PERMISSIVE for ALL to public using ((auth.role() = 'authenticated'::text));
create policy leads_adormecidos_all on public.leads_adormecidos as PERMISSIVE for ALL to public using (true) with check (true);
create policy auth_leads_jay on public.leads_jay as PERMISSIVE for ALL to public using ((auth.role() = 'authenticated'::text));
create policy allow_auth_pagamentos on public.pagamentos as PERMISSIVE for ALL to authenticated using (true) with check (true);
create policy "auth read pendentes" on public.pendentes as PERMISSIVE for SELECT to public using ((auth.role() = 'authenticated'::text));
create policy "auth write pendentes" on public.pendentes as PERMISSIVE for ALL to public using ((auth.role() = 'authenticated'::text));
create policy allow_all_cronograma on public.posts_cronograma as PERMISSIVE for ALL to public using (true) with check (true);
create policy allow_all_registro on public.posts_registro as PERMISSIVE for ALL to public using (true) with check (true);
create policy "allow all relatorio_diario" on public.relatorio_diario as PERMISSIVE for ALL to public using (true) with check (true);
create policy "allow delete relatorio_diario" on public.relatorio_diario as PERMISSIVE for DELETE to public using (true);
create policy rel_insert on public.relatorio_diario as PERMISSIVE for INSERT to authenticated with check (true);
create policy rel_select on public.relatorio_diario as PERMISSIVE for SELECT to authenticated using (true);
create policy rel_update on public.relatorio_diario as PERMISSIVE for UPDATE to authenticated using (true);
create policy public_delete on public.sant_club_registrations as PERMISSIVE for DELETE to anon using (true);
create policy public_select on public.sant_club_registrations as PERMISSIVE for SELECT to anon using (true);
create policy allow_auth_vendas on public.vendas as PERMISSIVE for ALL to authenticated using (true) with check (true);
create policy vendedoras_auth on public.vendedoras as PERMISSIVE for ALL to authenticated using (true) with check (true);
-- (anon_can_register_pendente e public_insert nao foram alteradas)
