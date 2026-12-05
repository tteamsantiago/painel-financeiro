import { serve } from 'https://deno.land/std@0.168.0/http/server.ts'
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

const CORS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
}

const NOTION_VERSION = '2022-06-28'
const DB_ALUNOS = '26e3324523a9810aa447000bc288157d'

function json(data: unknown, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { ...CORS, 'Content-Type': 'application/json' },
  })
}

serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: CORS })

  try {
    const sb = createClient(
      Deno.env.get('SUPABASE_URL')!,
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
    )

    const { data: cfg } = await sb
      .from('app_config')
      .select('valor')
      .eq('chave', 'notion_token')
      .maybeSingle()

    if (!cfg?.valor) return json({ error: 'notion_token nao configurado' }, 400)
    const token = cfg.valor

    const hoje = new Date()
    hoje.setHours(0, 0, 0, 0)
    const hojeStr = hoje.toISOString().slice(0, 10)
    const em30 = new Date(hoje)
    em30.setDate(hoje.getDate() + 30)
    const em30Str = em30.toISOString().slice(0, 10)

    let all: any[] = []
    let cursor: string | undefined

    do {
      const payload: any = {
        page_size: 100,
        filter: {
          and: [
            { property: 'Status', status: { equals: 'Ativo' } },
            { property: 'Final do Contrato', date: { is_not_empty: true } },
          ],
        },
      }
      if (cursor) payload.start_cursor = cursor

      const res = await fetch(
        `https://api.notion.com/v1/databases/${DB_ALUNOS}/query`,
        {
          method: 'POST',
          headers: {
            Authorization: `Bearer ${token}`,
            'Notion-Version': NOTION_VERSION,
            'Content-Type': 'application/json',
          },
          body: JSON.stringify(payload),
        },
      )

      if (!res.ok) {
        const err = await res.json().catch(() => ({}))
        throw new Error(`Notion ${res.status}: ${(err as any).message || res.statusText}`)
      }

      const result = await res.json()
      all = all.concat(result.results ?? [])
      cursor = result.has_more ? result.next_cursor : undefined
    } while (cursor)

    const vencidas: any[] = []
    const vencendo: any[] = []

    for (const page of all) {
      const finalContrato = page.properties?.['Final do Contrato']?.date?.start
      if (!finalContrato) continue

      const nome = page.properties?.['Nome']?.title?.[0]?.plain_text ?? '—'
      const plano = page.properties?.['Plano Vigente ']?.status?.name ?? ''

      if (finalContrato < hojeStr) {
        vencidas.push({ nome, final_contrato: finalContrato, plano })
      } else if (finalContrato <= em30Str) {
        vencendo.push({ nome, final_contrato: finalContrato, plano })
      }
    }

    vencidas.sort((a, b) => a.final_contrato.localeCompare(b.final_contrato))
    vencendo.sort((a, b) => a.final_contrato.localeCompare(b.final_contrato))

    return json({ vencidas, vencendo, hoje: hojeStr })
  } catch (e: any) {
    console.error('notion-contratos error:', e)
    return json({ error: e.message }, 500)
  }
})
