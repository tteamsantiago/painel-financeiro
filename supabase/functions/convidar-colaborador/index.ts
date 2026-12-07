import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type, x-user-email',
}

const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { ...corsHeaders, 'Content-Type': 'application/json' } })

// Perfis aceitos. "portal" = so a area da equipe do portal do aluno (sem painel financeiro).
const ROLES = ['admin', 'financeiro', 'crm', 'visualizador', 'portal']

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders })

  try {
    const supabase = createClient(
      Deno.env.get('SUPABASE_URL')!,
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
      { auth: { autoRefreshToken: false, persistSession: false } }
    )

    // SEGURANCA (07/12/2026): so um ADMIN ativo do painel pode usar esta funcao.
    // O e-mail vem do token de login validado, nunca do cabecalho x-user-email.
    const token = (req.headers.get('Authorization') ?? '').replace(/^Bearer\s+/i, '')
    const { data: authData, error: authErr } = await supabase.auth.getUser(token)
    const quemChama = authData?.user?.email?.toLowerCase()
    if (authErr || !quemChama) return json({ error: 'Não autenticado' }, 401)
    const { data: chamador } = await supabase
      .from('colaboradores').select('role, ativo').ilike('email', quemChama).maybeSingle()
    if (!chamador?.ativo || chamador.role !== 'admin') return json({ error: 'Sem permissão' }, 403)

    const { email, nome, role, acao, senha, paginas_permitidas } = await req.json()
    if (role && !ROLES.includes(role)) throw new Error('Role invalido')

    async function findUserByEmail(email: string) {
      for (let page = 1; page < 50; page++) {
        const { data } = await supabase.auth.admin.listUsers({ page, perPage: 1000 })
        const u = (data?.users || []).find((u: { email?: string }) => u.email?.toLowerCase() === email.toLowerCase())
        if (u) return u
        if ((data?.users || []).length < 1000) break
      }
      return null
    }

    // Remover colaborador
    if (acao === 'remover') {
      await supabase.from('colaboradores').update({ ativo: false }).eq('email', email)
      return json({ success: true, msg: 'Colaborador desativado' })
    }

    // Atualizar permissoes e/ou senha (so de quem ja e colaborador)
    if (acao === 'atualizar_permissoes' || acao === 'atualizar_role') {
      const { data: alvo } = await supabase.from('colaboradores').select('email').eq('email', email).maybeSingle()
      if (!alvo) throw new Error('Colaborador não encontrado')
      const updateData: Record<string, unknown> = {}
      if (role) updateData.role = role
      if (paginas_permitidas !== undefined) updateData.paginas_permitidas = paginas_permitidas
      if (Object.keys(updateData).length) {
        const { error } = await supabase.from('colaboradores').update(updateData).eq('email', email)
        if (error) throw error
      }
      if (senha && senha.length >= 6) {
        const user = await findUserByEmail(email)
        if (!user) throw new Error('Usuário não encontrado no Auth para atualizar senha')
        const { error: pwErr } = await supabase.auth.admin.updateUserById(user.id, { password: senha })
        if (pwErr) throw pwErr
      }
      return json({ success: true, msg: 'Permissoes atualizadas' })
    }

    // Criar novo colaborador
    if (!email || !nome || !role) throw new Error('Campos obrigatorios: email, nome, role')

    if (senha && senha.length >= 6) {
      const { error: authError } = await supabase.auth.admin.createUser({ email, password: senha, email_confirm: true })
      if (authError) {
        const jaExiste =
          authError.message.includes('already been registered') ||
          authError.message.toLowerCase().includes('already exists')
        if (!jaExiste) throw authError
        const user = await findUserByEmail(email)
        if (user) {
          const { error: pwErr } = await supabase.auth.admin.updateUserById(user.id, { password: senha })
          if (pwErr) throw pwErr
        }
      }
    } else {
      const { error: authError } = await supabase.auth.admin.inviteUserByEmail(email, {
        redirectTo: 'https://painel-financeiro-lilac.vercel.app',
      })
      if (authError && !authError.message.includes('already been registered')) throw authError
    }

    const upsertData: Record<string, unknown> = { email, nome, role, ativo: true, criado_por: quemChama }
    if (paginas_permitidas !== undefined) upsertData.paginas_permitidas = paginas_permitidas
    const { error: dbError } = await supabase.from('colaboradores').upsert(upsertData, { onConflict: 'email' })
    if (dbError) throw dbError

    return json({ success: true, msg: senha ? 'Usuario criado/atualizado: ' + email : 'Convite enviado para ' + email })
  } catch (err: unknown) {
    const msg = err instanceof Error ? err.message : String(err)
    return json({ error: msg }, 400)
  }
})
