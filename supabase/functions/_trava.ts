// TRAVA DE SEGURANCA (07/12/2026)
// So deixa passar quem esta logado E e colaborador ativo do painel (perfil diferente de "portal").
// Uso, logo apos tratar OPTIONS:  const bloqueio = await exigirEquipe(req); if (bloqueio) return bloqueio
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

export async function exigirEquipe(req: Request): Promise<Response | null> {
  const headers = {
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
    'Content-Type': 'application/json',
  }
  const sb = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!, {
    auth: { persistSession: false, autoRefreshToken: false },
  })
  const token = (req.headers.get('Authorization') ?? '').replace(/^Bearer\s+/i, '')
  const { data } = token ? await sb.auth.getUser(token) : { data: null }
  const email = data?.user?.email?.toLowerCase()
  if (!email) return new Response(JSON.stringify({ error: 'Não autenticado' }), { status: 401, headers })
  const { data: c } = await sb.from('colaboradores').select('role, ativo').ilike('email', email).maybeSingle()
  if (!c?.ativo || c.role === 'portal') {
    return new Response(JSON.stringify({ error: 'Sem permissão' }), { status: 403, headers })
  }
  return null
}
