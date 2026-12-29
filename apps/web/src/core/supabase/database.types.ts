
export type Json = string | number | boolean | null | { [key: string]: Json | undefined } | Json[]

export type Database = {
  
  "graphql_public": {
          Tables: {
            [_ in never]: never
          }
          Views: {
            [_ in never]: never
          }
          Functions: {
            "graphql":
{ Args: { "extensions"?: Json,"operationName"?: string,"query"?: string,"variables"?: Json }; Returns: Json
                           }
          }
          Enums: {
            [_ in never]: never
          }
          CompositeTypes: {
            [_ in never]: never
          }
        },"public": {
          Tables: {
            "agenda_escolar": {
                  Row: {
                    "atualizado_em": string | null,"atualizado_por": string | null,"aviso_dias": number,"criado_em": string,"criado_por": string | null,"data": string,"estudo": boolean,"guilda_id": string,"horario": string | null,"id": string,"tipo": Database["public"]['Enums']["tipo_agenda"],"titulo": string,"_texto_do_aviso": string | null,"_texto_do_lembrete": string | null
                  }
                  ComputedFields: "_texto_do_aviso" | "_texto_do_lembrete"
                  Insert: {
                    "atualizado_em"?: string | null,"atualizado_por"?: string | null,"aviso_dias"?: number,"criado_em"?: string,"criado_por"?: string | null,"data": string,"estudo"?: boolean,"guilda_id": string,"horario"?: string | null,"id"?: string,"tipo": Database["public"]['Enums']["tipo_agenda"],"titulo": string
                  }
                  Update: {
                    "atualizado_em"?: string | null,"atualizado_por"?: string | null,"aviso_dias"?: number,"criado_em"?: string,"criado_por"?: string | null,"data"?: string,"estudo"?: boolean,"guilda_id"?: string,"horario"?: string | null,"id"?: string,"tipo"?: Database["public"]['Enums']["tipo_agenda"],"titulo"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "agenda_escolar_guilda_id_fkey"
      columns: ["guilda_id"]
isOneToOne: false
      referencedRelation: "guildas"
      referencedColumns: ["id"]
    }
                  ]
                },"agenda_jogadores": {
                  Row: {
                    "agenda_id": string,"guilda_id": string,"jogador_id": string
                  }
                  ComputedFields: never
                  Insert: {
                    "agenda_id": string,"guilda_id": string,"jogador_id": string
                  }
                  Update: {
                    "agenda_id"?: string,"guilda_id"?: string,"jogador_id"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "agenda_jogadores_agenda_id_guilda_id_fkey"
      columns: ["agenda_id","guilda_id"]
isOneToOne: false
      referencedRelation: "agenda_escolar"
      referencedColumns: ["id","guilda_id"]
    },{
      foreignKeyName: "agenda_jogadores_jogador_id_guilda_id_fkey"
      columns: ["jogador_id","guilda_id"]
isOneToOne: false
      referencedRelation: "jogadores"
      referencedColumns: ["id","guilda_id"]
    },{
      foreignKeyName: "agenda_jogadores_jogador_id_guilda_id_fkey"
      columns: ["jogador_id","guilda_id"]
isOneToOne: false
      referencedRelation: "xp_por_habilidade"
      referencedColumns: ["jogador_id","guilda_id"]
    }
                  ]
                },"alertas": {
                  Row: {
                    "autor_id": string | null,"categoria": Database["public"]['Enums']["categoria_alerta"],"criado_em": string,"guilda_id": string,"id": string,"jogador_id": string | null,"precisa": boolean,"referencia_id": string | null,"resolvido_em": string | null,"resolvido_por": string | null,"texto": string | null,"titulo": string,"vale_ate": string | null
                  }
                  ComputedFields: never
                  Insert: {
                    "autor_id"?: string | null,"categoria": Database["public"]['Enums']["categoria_alerta"],"criado_em"?: string,"guilda_id": string,"id"?: string,"jogador_id"?: string | null,"precisa"?: boolean,"referencia_id"?: string | null,"resolvido_em"?: string | null,"resolvido_por"?: string | null,"texto"?: string | null,"titulo": string,"vale_ate"?: string | null
                  }
                  Update: {
                    "autor_id"?: string | null,"categoria"?: Database["public"]['Enums']["categoria_alerta"],"criado_em"?: string,"guilda_id"?: string,"id"?: string,"jogador_id"?: string | null,"precisa"?: boolean,"referencia_id"?: string | null,"resolvido_em"?: string | null,"resolvido_por"?: string | null,"texto"?: string | null,"titulo"?: string,"vale_ate"?: string | null
                  }
                  Relationships: [
                    {
      foreignKeyName: "alertas_guilda_id_fkey"
      columns: ["guilda_id"]
isOneToOne: false
      referencedRelation: "guildas"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "alertas_jogador_id_guilda_id_fkey"
      columns: ["jogador_id","guilda_id"]
isOneToOne: false
      referencedRelation: "jogadores"
      referencedColumns: ["id","guilda_id"]
    },{
      foreignKeyName: "alertas_jogador_id_guilda_id_fkey"
      columns: ["jogador_id","guilda_id"]
isOneToOne: false
      referencedRelation: "xp_por_habilidade"
      referencedColumns: ["jogador_id","guilda_id"]
    }
                  ]
                },"alertas_lidos": {
                  Row: {
                    "alerta_id": string,"lido_em": string,"usuario_id": string
                  }
                  ComputedFields: never
                  Insert: {
                    "alerta_id": string,"lido_em"?: string,"usuario_id": string
                  }
                  Update: {
                    "alerta_id"?: string,"lido_em"?: string,"usuario_id"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "alertas_lidos_alerta_id_fkey"
      columns: ["alerta_id"]
isOneToOne: false
      referencedRelation: "alertas"
      referencedColumns: ["id"]
    }
                  ]
                },"aparelhos": {
                  Row: {
                    "conectado_por": string | null,"criado_em": string,"desconectado_em": string | null,"guilda_id": string,"id": string,"nome": string,"token_hash": string,"ultimo_uso_em": string | null,"uso": Database["public"]['Enums']["uso_aparelho"]
                  }
                  ComputedFields: never
                  Insert: {
                    "conectado_por"?: string | null,"criado_em"?: string,"desconectado_em"?: string | null,"guilda_id": string,"id"?: string,"nome"?: string,"token_hash": string,"ultimo_uso_em"?: string | null,"uso": Database["public"]['Enums']["uso_aparelho"]
                  }
                  Update: {
                    "conectado_por"?: string | null,"criado_em"?: string,"desconectado_em"?: string | null,"guilda_id"?: string,"id"?: string,"nome"?: string,"token_hash"?: string,"ultimo_uso_em"?: string | null,"uso"?: Database["public"]['Enums']["uso_aparelho"]
                  }
                  Relationships: [
                    {
      foreignKeyName: "aparelhos_guilda_id_fkey"
      columns: ["guilda_id"]
isOneToOne: false
      referencedRelation: "guildas"
      referencedColumns: ["id"]
    }
                  ]
                },"aparelhos_da_conta": {
                  Row: {
                    "criado_em": string,"id": string,"token_hash": string,"ultimo_uso_em": string,"usuario_id": string
                  }
                  ComputedFields: never
                  Insert: {
                    "criado_em"?: string,"id"?: string,"token_hash": string,"ultimo_uso_em"?: string,"usuario_id": string
                  }
                  Update: {
                    "criado_em"?: string,"id"?: string,"token_hash"?: string,"ultimo_uso_em"?: string,"usuario_id"?: string
                  }
                  Relationships: [
                    
                  ]
                },"chefes": {
                  Row: {
                    "artigo": string,"codigo": string,"habilidade_kid": string,"habilidade_teen": string,"nome": string,"ordem": number
                  }
                  ComputedFields: never
                  Insert: {
                    "artigo": string,"codigo": string,"habilidade_kid": string,"habilidade_teen": string,"nome": string,"ordem": number
                  }
                  Update: {
                    "artigo"?: string,"codigo"?: string,"habilidade_kid"?: string,"habilidade_teen"?: string,"nome"?: string,"ordem"?: number
                  }
                  Relationships: [
                    {
      foreignKeyName: "chefes_habilidade_kid_fkey"
      columns: ["habilidade_kid"]
isOneToOne: false
      referencedRelation: "habilidades"
      referencedColumns: ["codigo"]
    },{
      foreignKeyName: "chefes_habilidade_kid_fkey"
      columns: ["habilidade_kid"]
isOneToOne: false
      referencedRelation: "xp_por_habilidade"
      referencedColumns: ["habilidade"]
    },{
      foreignKeyName: "chefes_habilidade_teen_fkey"
      columns: ["habilidade_teen"]
isOneToOne: false
      referencedRelation: "habilidades"
      referencedColumns: ["codigo"]
    },{
      foreignKeyName: "chefes_habilidade_teen_fkey"
      columns: ["habilidade_teen"]
isOneToOne: false
      referencedRelation: "xp_por_habilidade"
      referencedColumns: ["habilidade"]
    }
                  ]
                },"chefes_semana": {
                  Row: {
                    "bau_aberto_em": string | null,"chefe": string | null,"criado_em": string,"dano": number,"derrotado_em": string | null,"desde": string | null,"guilda_id": string,"habilidade": string | null,"id": string,"jogador_id": string,"missoes": number | null,"sairam": (string)[],"semana": string,"vida_total": number | null,"visto_em": string | null
                  }
                  ComputedFields: never
                  Insert: {
                    "bau_aberto_em"?: string | null,"chefe"?: string | null,"criado_em"?: string,"dano"?: number,"derrotado_em"?: string | null,"desde"?: string | null,"guilda_id": string,"habilidade"?: string | null,"id"?: string,"jogador_id": string,"missoes"?: number | null,"sairam"?: (string)[],"semana": string,"vida_total"?: number | null,"visto_em"?: string | null
                  }
                  Update: {
                    "bau_aberto_em"?: string | null,"chefe"?: string | null,"criado_em"?: string,"dano"?: number,"derrotado_em"?: string | null,"desde"?: string | null,"guilda_id"?: string,"habilidade"?: string | null,"id"?: string,"jogador_id"?: string,"missoes"?: number | null,"sairam"?: (string)[],"semana"?: string,"vida_total"?: number | null,"visto_em"?: string | null
                  }
                  Relationships: [
                    {
      foreignKeyName: "chefes_semana_chefe_fkey"
      columns: ["chefe"]
isOneToOne: false
      referencedRelation: "chefes"
      referencedColumns: ["codigo"]
    },{
      foreignKeyName: "chefes_semana_habilidade_fkey"
      columns: ["habilidade"]
isOneToOne: false
      referencedRelation: "habilidades"
      referencedColumns: ["codigo"]
    },{
      foreignKeyName: "chefes_semana_habilidade_fkey"
      columns: ["habilidade"]
isOneToOne: false
      referencedRelation: "xp_por_habilidade"
      referencedColumns: ["habilidade"]
    },{
      foreignKeyName: "chefes_semana_jogador_id_guilda_id_fkey"
      columns: ["jogador_id","guilda_id"]
isOneToOne: false
      referencedRelation: "jogadores"
      referencedColumns: ["id","guilda_id"]
    },{
      foreignKeyName: "chefes_semana_jogador_id_guilda_id_fkey"
      columns: ["jogador_id","guilda_id"]
isOneToOne: false
      referencedRelation: "xp_por_habilidade"
      referencedColumns: ["jogador_id","guilda_id"]
    }
                  ]
                },"codigos_conexao": {
                  Row: {
                    "aparelho_id": string | null,"codigo": string,"criado_em": string,"criado_por": string | null,"expira_em": string,"guilda_id": string,"id": string,"usado_em": string | null
                  }
                  ComputedFields: never
                  Insert: {
                    "aparelho_id"?: string | null,"codigo"?: string,"criado_em"?: string,"criado_por"?: string | null,"expira_em"?: string,"guilda_id": string,"id"?: string,"usado_em"?: string | null
                  }
                  Update: {
                    "aparelho_id"?: string | null,"codigo"?: string,"criado_em"?: string,"criado_por"?: string | null,"expira_em"?: string,"guilda_id"?: string,"id"?: string,"usado_em"?: string | null
                  }
                  Relationships: [
                    {
      foreignKeyName: "codigos_conexao_aparelho_fk"
      columns: ["aparelho_id"]
isOneToOne: false
      referencedRelation: "aparelhos"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "codigos_conexao_guilda_id_fkey"
      columns: ["guilda_id"]
isOneToOne: false
      referencedRelation: "guildas"
      referencedColumns: ["id"]
    }
                  ]
                },"combinados": {
                  Row: {
                    "alterado_em": string | null,"alterado_por": string | null,"consequencia": string | null,"consequencia_antes": string | null,"conversa_em": string | null,"criado_em": string,"criado_por": string | null,"criterios_em": string | null,"encerrado_em": string | null,"encerrado_por": string | null,"guilda_id": string,"id": string,"jogador_id": string,"muda_em": string | null,"pausado_em": string | null,"pausado_por": string | null,"rascunho_de": string | null,"status": Database["public"]['Enums']["status_combinado"],"titulo": string,"titulo_antes": string | null,"vale_desde": string | null
                  }
                  ComputedFields: never
                  Insert: {
                    "alterado_em"?: string | null,"alterado_por"?: string | null,"consequencia"?: string | null,"consequencia_antes"?: string | null,"conversa_em"?: string | null,"criado_em"?: string,"criado_por"?: string | null,"criterios_em"?: string | null,"encerrado_em"?: string | null,"encerrado_por"?: string | null,"guilda_id": string,"id"?: string,"jogador_id": string,"muda_em"?: string | null,"pausado_em"?: string | null,"pausado_por"?: string | null,"rascunho_de"?: string | null,"status": Database["public"]['Enums']["status_combinado"],"titulo": string,"titulo_antes"?: string | null,"vale_desde"?: string | null
                  }
                  Update: {
                    "alterado_em"?: string | null,"alterado_por"?: string | null,"consequencia"?: string | null,"consequencia_antes"?: string | null,"conversa_em"?: string | null,"criado_em"?: string,"criado_por"?: string | null,"criterios_em"?: string | null,"encerrado_em"?: string | null,"encerrado_por"?: string | null,"guilda_id"?: string,"id"?: string,"jogador_id"?: string,"muda_em"?: string | null,"pausado_em"?: string | null,"pausado_por"?: string | null,"rascunho_de"?: string | null,"status"?: Database["public"]['Enums']["status_combinado"],"titulo"?: string,"titulo_antes"?: string | null,"vale_desde"?: string | null
                  }
                  Relationships: [
                    {
      foreignKeyName: "combinados_jogador_id_guilda_id_fkey"
      columns: ["jogador_id","guilda_id"]
isOneToOne: false
      referencedRelation: "jogadores"
      referencedColumns: ["id","guilda_id"]
    },{
      foreignKeyName: "combinados_jogador_id_guilda_id_fkey"
      columns: ["jogador_id","guilda_id"]
isOneToOne: false
      referencedRelation: "xp_por_habilidade"
      referencedColumns: ["jogador_id","guilda_id"]
    },{
      foreignKeyName: "combinados_rascunho_de_fkey"
      columns: ["rascunho_de"]
isOneToOne: false
      referencedRelation: "combinados"
      referencedColumns: ["id"]
    }
                  ]
                },"convites": {
                  Row: {
                    "codigo": string,"convidado_por": string | null,"criado_em": string,"email": string,"expira_em": string,"guilda_id": string,"id": string,"papel": Database["public"]['Enums']["papel_guardiao"],"respondido_em": string | null,"status": Database["public"]['Enums']["status_convite"],"token": string
                  }
                  ComputedFields: never
                  Insert: {
                    "codigo"?: string,"convidado_por"?: string | null,"criado_em"?: string,"email": string,"expira_em"?: string,"guilda_id": string,"id"?: string,"papel": Database["public"]['Enums']["papel_guardiao"],"respondido_em"?: string | null,"status"?: Database["public"]['Enums']["status_convite"],"token"?: string
                  }
                  Update: {
                    "codigo"?: string,"convidado_por"?: string | null,"criado_em"?: string,"email"?: string,"expira_em"?: string,"guilda_id"?: string,"id"?: string,"papel"?: Database["public"]['Enums']["papel_guardiao"],"respondido_em"?: string | null,"status"?: Database["public"]['Enums']["status_convite"],"token"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "convites_guilda_id_fkey"
      columns: ["guilda_id"]
isOneToOne: false
      referencedRelation: "guildas"
      referencedColumns: ["id"]
    }
                  ]
                },"credenciais_jogador": {
                  Row: {
                    "atualizado_em": string,"jogador_id": string,"segredo_hash": string | null
                  }
                  ComputedFields: never
                  Insert: {
                    "atualizado_em"?: string,"jogador_id": string,"segredo_hash"?: string | null
                  }
                  Update: {
                    "atualizado_em"?: string,"jogador_id"?: string,"segredo_hash"?: string | null
                  }
                  Relationships: [
                    {
      foreignKeyName: "credenciais_jogador_jogador_id_fkey"
      columns: ["jogador_id"]
isOneToOne: true
      referencedRelation: "jogadores"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "credenciais_jogador_jogador_id_fkey"
      columns: ["jogador_id"]
isOneToOne: true
      referencedRelation: "xp_por_habilidade"
      referencedColumns: ["jogador_id"]
    }
                  ]
                },"entradas_da_conta": {
                  Row: {
                    "avisado_em": string | null,"avisar": boolean,"conferida_em": string | null,"criado_em": string,"navegador": string | null,"nome": string | null,"novo": boolean | null,"sessao_id": string,"tentativa_em": string | null,"usuario_id": string
                  }
                  ComputedFields: never
                  Insert: {
                    "avisado_em"?: string | null,"avisar": boolean,"conferida_em"?: string | null,"criado_em"?: string,"navegador"?: string | null,"nome"?: string | null,"novo"?: boolean | null,"sessao_id": string,"tentativa_em"?: string | null,"usuario_id": string
                  }
                  Update: {
                    "avisado_em"?: string | null,"avisar"?: boolean,"conferida_em"?: string | null,"criado_em"?: string,"navegador"?: string | null,"nome"?: string | null,"novo"?: boolean | null,"sessao_id"?: string,"tentativa_em"?: string | null,"usuario_id"?: string
                  }
                  Relationships: [
                    
                  ]
                },"guardioes": {
                  Row: {
                    "criado_em": string,"id": string,"nome": string
                  }
                  ComputedFields: never
                  Insert: {
                    "criado_em"?: string,"id": string,"nome": string
                  }
                  Update: {
                    "criado_em"?: string,"id"?: string,"nome"?: string
                  }
                  Relationships: [
                    
                  ]
                },"guardioes_guildas": {
                  Row: {
                    "criado_em": string,"guilda_id": string,"papel": Database["public"]['Enums']["papel_guardiao"],"usuario_id": string
                  }
                  ComputedFields: never
                  Insert: {
                    "criado_em"?: string,"guilda_id": string,"papel": Database["public"]['Enums']["papel_guardiao"],"usuario_id": string
                  }
                  Update: {
                    "criado_em"?: string,"guilda_id"?: string,"papel"?: Database["public"]['Enums']["papel_guardiao"],"usuario_id"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "guardioes_guildas_guilda_id_fkey"
      columns: ["guilda_id"]
isOneToOne: false
      referencedRelation: "guildas"
      referencedColumns: ["id"]
    }
                  ]
                },"guildas": {
                  Row: {
                    "criado_em": string,"criado_por": string | null,"id": string,"nome": string
                  }
                  ComputedFields: never
                  Insert: {
                    "criado_em"?: string,"criado_por"?: string | null,"id"?: string,"nome": string
                  }
                  Update: {
                    "criado_em"?: string,"criado_por"?: string | null,"id"?: string,"nome"?: string
                  }
                  Relationships: [
                    
                  ]
                },"habilidades": {
                  Row: {
                    "codigo": string,"nome_kid": string,"nome_teen": string,"ordem": number
                  }
                  ComputedFields: never
                  Insert: {
                    "codigo": string,"nome_kid": string,"nome_teen": string,"ordem": number
                  }
                  Update: {
                    "codigo"?: string,"nome_kid"?: string,"nome_teen"?: string,"ordem"?: number
                  }
                  Relationships: [
                    
                  ]
                },"historico_guilda": {
                  Row: {
                    "acao": string,"aparelho_id": string | null,"autor_id": string | null,"convite_id": string | null,"criado_em": string,"guilda_id": string,"id": string,"jogador_id": string | null,"missao_id": string | null,"titulo": string | null,"usuario_id": string | null
                  }
                  ComputedFields: never
                  Insert: {
                    "acao": string,"aparelho_id"?: string | null,"autor_id"?: string | null,"convite_id"?: string | null,"criado_em"?: string,"guilda_id": string,"id"?: string,"jogador_id"?: string | null,"missao_id"?: string | null,"titulo"?: string | null,"usuario_id"?: string | null
                  }
                  Update: {
                    "acao"?: string,"aparelho_id"?: string | null,"autor_id"?: string | null,"convite_id"?: string | null,"criado_em"?: string,"guilda_id"?: string,"id"?: string,"jogador_id"?: string | null,"missao_id"?: string | null,"titulo"?: string | null,"usuario_id"?: string | null
                  }
                  Relationships: [
                    {
      foreignKeyName: "historico_guilda_aparelho_id_fkey"
      columns: ["aparelho_id"]
isOneToOne: false
      referencedRelation: "aparelhos"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "historico_guilda_convite_id_fkey"
      columns: ["convite_id"]
isOneToOne: false
      referencedRelation: "convites"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "historico_guilda_guilda_id_fkey"
      columns: ["guilda_id"]
isOneToOne: false
      referencedRelation: "guildas"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "historico_guilda_jogador_id_fkey"
      columns: ["jogador_id"]
isOneToOne: false
      referencedRelation: "jogadores"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "historico_guilda_jogador_id_fkey"
      columns: ["jogador_id"]
isOneToOne: false
      referencedRelation: "xp_por_habilidade"
      referencedColumns: ["jogador_id"]
    },{
      foreignKeyName: "historico_guilda_missao_id_fkey"
      columns: ["missao_id"]
isOneToOne: false
      referencedRelation: "missoes"
      referencedColumns: ["id"]
    }
                  ]
                },"itens_heroi": {
                  Row: {
                    "artigo_fofo": string | null,"artigo_radical": string | null,"codigo": string,"lugar": string,"nivel": number,"nome_fofo": string | null,"nome_radical": string | null,"preco": number,"raro": boolean
                  }
                  ComputedFields: never
                  Insert: {
                    "artigo_fofo"?: string | null,"artigo_radical"?: string | null,"codigo": string,"lugar": string,"nivel": number,"nome_fofo"?: string | null,"nome_radical"?: string | null,"preco": number,"raro"?: boolean
                  }
                  Update: {
                    "artigo_fofo"?: string | null,"artigo_radical"?: string | null,"codigo"?: string,"lugar"?: string,"nivel"?: number,"nome_fofo"?: string | null,"nome_radical"?: string | null,"preco"?: number,"raro"?: boolean
                  }
                  Relationships: [
                    
                  ]
                },"itens_jogador": {
                  Row: {
                    "comprado_em": string,"guilda_id": string,"item": string,"jogador_id": string,"usando": boolean
                  }
                  ComputedFields: never
                  Insert: {
                    "comprado_em"?: string,"guilda_id": string,"item": string,"jogador_id": string,"usando"?: boolean
                  }
                  Update: {
                    "comprado_em"?: string,"guilda_id"?: string,"item"?: string,"jogador_id"?: string,"usando"?: boolean
                  }
                  Relationships: [
                    {
      foreignKeyName: "itens_jogador_item_fkey"
      columns: ["item"]
isOneToOne: false
      referencedRelation: "itens_heroi"
      referencedColumns: ["codigo"]
    },{
      foreignKeyName: "itens_jogador_jogador_id_guilda_id_fkey"
      columns: ["jogador_id","guilda_id"]
isOneToOne: false
      referencedRelation: "jogadores"
      referencedColumns: ["id","guilda_id"]
    },{
      foreignKeyName: "itens_jogador_jogador_id_guilda_id_fkey"
      columns: ["jogador_id","guilda_id"]
isOneToOne: false
      referencedRelation: "xp_por_habilidade"
      referencedColumns: ["jogador_id","guilda_id"]
    }
                  ]
                },"jogadores": {
                  Row: {
                    "criado_em": string,"criado_por": string | null,"estilo_heroi": Database["public"]['Enums']["estilo_heroi"],"faixa_idade": Database["public"]['Enums']["faixa_idade"],"guilda_id": string,"id": string,"modo_entrada": Database["public"]['Enums']["modo_entrada"],"nome": string,"versao": string
                  }
                  ComputedFields: never
                  Insert: {
                    "criado_em"?: string,"criado_por"?: string | null,"estilo_heroi": Database["public"]['Enums']["estilo_heroi"],"faixa_idade": Database["public"]['Enums']["faixa_idade"],"guilda_id": string,"id"?: string,"modo_entrada": Database["public"]['Enums']["modo_entrada"],"nome": string,"versao"?: never
                  }
                  Update: {
                    "criado_em"?: string,"criado_por"?: string | null,"estilo_heroi"?: Database["public"]['Enums']["estilo_heroi"],"faixa_idade"?: Database["public"]['Enums']["faixa_idade"],"guilda_id"?: string,"id"?: string,"modo_entrada"?: Database["public"]['Enums']["modo_entrada"],"nome"?: string,"versao"?: never
                  }
                  Relationships: [
                    {
      foreignKeyName: "jogadores_guilda_id_fkey"
      columns: ["guilda_id"]
isOneToOne: false
      referencedRelation: "guildas"
      referencedColumns: ["id"]
    }
                  ]
                },"lancamentos_estrelas": {
                  Row: {
                    "chefe_semana_id": string | null,"criado_em": string,"data": string | null,"guilda_id": string,"id": string,"item": string | null,"jogador_id": string,"tipo": Database["public"]['Enums']["tipo_lancamento_estrela"],"valor": number
                  }
                  ComputedFields: never
                  Insert: {
                    "chefe_semana_id"?: string | null,"criado_em"?: string,"data"?: string | null,"guilda_id": string,"id"?: string,"item"?: string | null,"jogador_id": string,"tipo": Database["public"]['Enums']["tipo_lancamento_estrela"],"valor": number
                  }
                  Update: {
                    "chefe_semana_id"?: string | null,"criado_em"?: string,"data"?: string | null,"guilda_id"?: string,"id"?: string,"item"?: string | null,"jogador_id"?: string,"tipo"?: Database["public"]['Enums']["tipo_lancamento_estrela"],"valor"?: number
                  }
                  Relationships: [
                    {
      foreignKeyName: "lancamentos_estrelas_chefe_semana_id_jogador_id_fkey"
      columns: ["chefe_semana_id","jogador_id"]
isOneToOne: false
      referencedRelation: "chefes_semana"
      referencedColumns: ["id","jogador_id"]
    },{
      foreignKeyName: "lancamentos_estrelas_jogador_id_guilda_id_fkey"
      columns: ["jogador_id","guilda_id"]
isOneToOne: false
      referencedRelation: "jogadores"
      referencedColumns: ["id","guilda_id"]
    },{
      foreignKeyName: "lancamentos_estrelas_jogador_id_guilda_id_fkey"
      columns: ["jogador_id","guilda_id"]
isOneToOne: false
      referencedRelation: "xp_por_habilidade"
      referencedColumns: ["jogador_id","guilda_id"]
    },{
      foreignKeyName: "lancamentos_estrelas_jogador_id_item_fkey"
      columns: ["jogador_id","item"]
isOneToOne: false
      referencedRelation: "itens_jogador"
      referencedColumns: ["jogador_id","item"]
    }
                  ]
                },"lancamentos_moedas": {
                  Row: {
                    "criado_em": string,"criado_por": string | null,"guilda_id": string,"id": string,"jogador_id": string,"ocorrencia_id": string | null,"pedido_id": string | null,"tipo": Database["public"]['Enums']["tipo_lancamento"],"valor": number
                  }
                  ComputedFields: never
                  Insert: {
                    "criado_em"?: string,"criado_por"?: string | null,"guilda_id": string,"id"?: string,"jogador_id": string,"ocorrencia_id"?: string | null,"pedido_id"?: string | null,"tipo": Database["public"]['Enums']["tipo_lancamento"],"valor": number
                  }
                  Update: {
                    "criado_em"?: string,"criado_por"?: string | null,"guilda_id"?: string,"id"?: string,"jogador_id"?: string,"ocorrencia_id"?: string | null,"pedido_id"?: string | null,"tipo"?: Database["public"]['Enums']["tipo_lancamento"],"valor"?: number
                  }
                  Relationships: [
                    {
      foreignKeyName: "lancamentos_moedas_jogador_id_guilda_id_fkey"
      columns: ["jogador_id","guilda_id"]
isOneToOne: false
      referencedRelation: "jogadores"
      referencedColumns: ["id","guilda_id"]
    },{
      foreignKeyName: "lancamentos_moedas_jogador_id_guilda_id_fkey"
      columns: ["jogador_id","guilda_id"]
isOneToOne: false
      referencedRelation: "xp_por_habilidade"
      referencedColumns: ["jogador_id","guilda_id"]
    },{
      foreignKeyName: "lancamentos_moedas_ocorrencia_id_fkey"
      columns: ["ocorrencia_id"]
isOneToOne: false
      referencedRelation: "missoes_dia"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "lancamentos_moedas_pedido_id_fkey"
      columns: ["pedido_id"]
isOneToOne: false
      referencedRelation: "pedidos_loja"
      referencedColumns: ["id"]
    }
                  ]
                },"lancamentos_xp": {
                  Row: {
                    "criado_em": string,"guilda_id": string,"habilidade": string,"id": string,"jogador_id": string,"missoes": number,"ocorrencia_id": string | null,"xp": number
                  }
                  ComputedFields: never
                  Insert: {
                    "criado_em"?: string,"guilda_id": string,"habilidade": string,"id"?: string,"jogador_id": string,"missoes"?: number,"ocorrencia_id"?: string | null,"xp": number
                  }
                  Update: {
                    "criado_em"?: string,"guilda_id"?: string,"habilidade"?: string,"id"?: string,"jogador_id"?: string,"missoes"?: number,"ocorrencia_id"?: string | null,"xp"?: number
                  }
                  Relationships: [
                    {
      foreignKeyName: "lancamentos_xp_habilidade_fkey"
      columns: ["habilidade"]
isOneToOne: false
      referencedRelation: "habilidades"
      referencedColumns: ["codigo"]
    },{
      foreignKeyName: "lancamentos_xp_habilidade_fkey"
      columns: ["habilidade"]
isOneToOne: false
      referencedRelation: "xp_por_habilidade"
      referencedColumns: ["habilidade"]
    },{
      foreignKeyName: "lancamentos_xp_jogador_id_guilda_id_fkey"
      columns: ["jogador_id","guilda_id"]
isOneToOne: false
      referencedRelation: "jogadores"
      referencedColumns: ["id","guilda_id"]
    },{
      foreignKeyName: "lancamentos_xp_jogador_id_guilda_id_fkey"
      columns: ["jogador_id","guilda_id"]
isOneToOne: false
      referencedRelation: "xp_por_habilidade"
      referencedColumns: ["jogador_id","guilda_id"]
    },{
      foreignKeyName: "lancamentos_xp_ocorrencia_id_fkey"
      columns: ["ocorrencia_id"]
isOneToOne: true
      referencedRelation: "missoes_dia"
      referencedColumns: ["id"]
    }
                  ]
                },"medalhas": {
                  Row: {
                    "codigo": string,"meta": number,"nome_kid": string,"nome_teen": string,"ordem": number
                  }
                  ComputedFields: never
                  Insert: {
                    "codigo": string,"meta": number,"nome_kid": string,"nome_teen": string,"ordem": number
                  }
                  Update: {
                    "codigo"?: string,"meta"?: number,"nome_kid"?: string,"nome_teen"?: string,"ordem"?: number
                  }
                  Relationships: [
                    
                  ]
                },"medalhas_jogador": {
                  Row: {
                    "ganha_em": string,"guilda_id": string,"jogador_id": string,"medalha": string
                  }
                  ComputedFields: never
                  Insert: {
                    "ganha_em"?: string,"guilda_id": string,"jogador_id": string,"medalha": string
                  }
                  Update: {
                    "ganha_em"?: string,"guilda_id"?: string,"jogador_id"?: string,"medalha"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "medalhas_jogador_jogador_id_guilda_id_fkey"
      columns: ["jogador_id","guilda_id"]
isOneToOne: false
      referencedRelation: "jogadores"
      referencedColumns: ["id","guilda_id"]
    },{
      foreignKeyName: "medalhas_jogador_jogador_id_guilda_id_fkey"
      columns: ["jogador_id","guilda_id"]
isOneToOne: false
      referencedRelation: "xp_por_habilidade"
      referencedColumns: ["jogador_id","guilda_id"]
    },{
      foreignKeyName: "medalhas_jogador_medalha_fkey"
      columns: ["medalha"]
isOneToOne: false
      referencedRelation: "medalhas"
      referencedColumns: ["codigo"]
    }
                  ]
                },"missoes": {
                  Row: {
                    "agenda_id": string | null,"atualizado_em": string | null,"atualizado_por": string | null,"confirmacao": Database["public"]['Enums']["confirmacao_missao"],"criado_em": string,"criado_por": string | null,"data_unica": string | null,"dias_semana": (number)[] | null,"dificuldade": Database["public"]['Enums']["dificuldade_missao"],"etapas": (string)[],"guilda_id": string,"habilidade": string,"horario": string | null,"icone": string,"id": string,"minutos": number | null,"moedas": number,"opcoes": (string)[],"opcoes_icones": (string)[],"pedido": string | null,"periodo": Database["public"]['Enums']["periodo_dia"],"removida_em": string | null,"repeticao": Database["public"]['Enums']["repeticao_missao"],"so_neste_dia": boolean,"titulo": string
                  }
                  ComputedFields: never
                  Insert: {
                    "agenda_id"?: string | null,"atualizado_em"?: string | null,"atualizado_por"?: string | null,"confirmacao"?: Database["public"]['Enums']["confirmacao_missao"],"criado_em"?: string,"criado_por"?: string | null,"data_unica"?: string | null,"dias_semana"?: (number)[] | null,"dificuldade"?: Database["public"]['Enums']["dificuldade_missao"],"etapas"?: (string)[],"guilda_id": string,"habilidade"?: string,"horario"?: string | null,"icone": string,"id"?: string,"minutos"?: number | null,"moedas"?: number,"opcoes"?: (string)[],"opcoes_icones"?: (string)[],"pedido"?: string | null,"periodo": Database["public"]['Enums']["periodo_dia"],"removida_em"?: string | null,"repeticao": Database["public"]['Enums']["repeticao_missao"],"so_neste_dia"?: boolean,"titulo": string
                  }
                  Update: {
                    "agenda_id"?: string | null,"atualizado_em"?: string | null,"atualizado_por"?: string | null,"confirmacao"?: Database["public"]['Enums']["confirmacao_missao"],"criado_em"?: string,"criado_por"?: string | null,"data_unica"?: string | null,"dias_semana"?: (number)[] | null,"dificuldade"?: Database["public"]['Enums']["dificuldade_missao"],"etapas"?: (string)[],"guilda_id"?: string,"habilidade"?: string,"horario"?: string | null,"icone"?: string,"id"?: string,"minutos"?: number | null,"moedas"?: number,"opcoes"?: (string)[],"opcoes_icones"?: (string)[],"pedido"?: string | null,"periodo"?: Database["public"]['Enums']["periodo_dia"],"removida_em"?: string | null,"repeticao"?: Database["public"]['Enums']["repeticao_missao"],"so_neste_dia"?: boolean,"titulo"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "missoes_agenda_id_fkey"
      columns: ["agenda_id"]
isOneToOne: false
      referencedRelation: "agenda_escolar"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "missoes_guilda_id_fkey"
      columns: ["guilda_id"]
isOneToOne: false
      referencedRelation: "guildas"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "missoes_habilidade_fkey"
      columns: ["habilidade"]
isOneToOne: false
      referencedRelation: "habilidades"
      referencedColumns: ["codigo"]
    },{
      foreignKeyName: "missoes_habilidade_fkey"
      columns: ["habilidade"]
isOneToOne: false
      referencedRelation: "xp_por_habilidade"
      referencedColumns: ["habilidade"]
    }
                  ]
                },"missoes_dia": {
                  Row: {
                    "aprovado_em": string | null,"aprovado_por": string | null,"autonomia": boolean,"confirmacao": Database["public"]['Enums']["confirmacao_missao"],"contou_em": string | null,"criado_em": string,"data": string,"devolvido_em": string | null,"devolvido_por": string | null,"elogiado_em": string | null,"elogiado_por": string | null,"escolha": number | null,"feita_em": string | null,"frase": string | null,"guilda_id": string,"habilidade": string,"horario": string | null,"icone": string,"id": string,"jogador_id": string,"missao_id": string,"moedas": number,"periodo": Database["public"]['Enums']["periodo_dia"],"prova_caminho": string | null,"prova_enviada_em": string | null,"recado_aprovacao": string | null,"recado_devolucao": string | null,"so_neste_dia": boolean,"status": Database["public"]['Enums']["status_ocorrencia"],"titulo": string,"uma_vez": boolean,"xp": number,"_prova_em_uso": boolean | null,"conta_para_chefe": boolean | null,"prova_expirou": boolean | null,"situacao_missao": string | null
                  }
                  ComputedFields: "_prova_em_uso" | "conta_para_chefe" | "prova_expirou" | "situacao_missao"
                  Insert: {
                    "aprovado_em"?: string | null,"aprovado_por"?: string | null,"autonomia"?: boolean,"confirmacao": Database["public"]['Enums']["confirmacao_missao"],"contou_em"?: string | null,"criado_em"?: string,"data": string,"devolvido_em"?: string | null,"devolvido_por"?: string | null,"elogiado_em"?: string | null,"elogiado_por"?: string | null,"escolha"?: number | null,"feita_em"?: string | null,"frase"?: string | null,"guilda_id": string,"habilidade": string,"horario"?: string | null,"icone": string,"id"?: string,"jogador_id": string,"missao_id": string,"moedas": number,"periodo": Database["public"]['Enums']["periodo_dia"],"prova_caminho"?: string | null,"prova_enviada_em"?: string | null,"recado_aprovacao"?: string | null,"recado_devolucao"?: string | null,"so_neste_dia"?: boolean,"status"?: Database["public"]['Enums']["status_ocorrencia"],"titulo": string,"uma_vez"?: boolean,"xp": number
                  }
                  Update: {
                    "aprovado_em"?: string | null,"aprovado_por"?: string | null,"autonomia"?: boolean,"confirmacao"?: Database["public"]['Enums']["confirmacao_missao"],"contou_em"?: string | null,"criado_em"?: string,"data"?: string,"devolvido_em"?: string | null,"devolvido_por"?: string | null,"elogiado_em"?: string | null,"elogiado_por"?: string | null,"escolha"?: number | null,"feita_em"?: string | null,"frase"?: string | null,"guilda_id"?: string,"habilidade"?: string,"horario"?: string | null,"icone"?: string,"id"?: string,"jogador_id"?: string,"missao_id"?: string,"moedas"?: number,"periodo"?: Database["public"]['Enums']["periodo_dia"],"prova_caminho"?: string | null,"prova_enviada_em"?: string | null,"recado_aprovacao"?: string | null,"recado_devolucao"?: string | null,"so_neste_dia"?: boolean,"status"?: Database["public"]['Enums']["status_ocorrencia"],"titulo"?: string,"uma_vez"?: boolean,"xp"?: number
                  }
                  Relationships: [
                    {
      foreignKeyName: "missoes_dia_habilidade_fkey"
      columns: ["habilidade"]
isOneToOne: false
      referencedRelation: "habilidades"
      referencedColumns: ["codigo"]
    },{
      foreignKeyName: "missoes_dia_habilidade_fkey"
      columns: ["habilidade"]
isOneToOne: false
      referencedRelation: "xp_por_habilidade"
      referencedColumns: ["habilidade"]
    },{
      foreignKeyName: "missoes_dia_jogador_id_guilda_id_fkey"
      columns: ["jogador_id","guilda_id"]
isOneToOne: false
      referencedRelation: "jogadores"
      referencedColumns: ["id","guilda_id"]
    },{
      foreignKeyName: "missoes_dia_jogador_id_guilda_id_fkey"
      columns: ["jogador_id","guilda_id"]
isOneToOne: false
      referencedRelation: "xp_por_habilidade"
      referencedColumns: ["jogador_id","guilda_id"]
    },{
      foreignKeyName: "missoes_dia_missao_id_guilda_id_fkey"
      columns: ["missao_id","guilda_id"]
isOneToOne: false
      referencedRelation: "missoes"
      referencedColumns: ["id","guilda_id"]
    }
                  ]
                },"missoes_jogadores": {
                  Row: {
                    "autonomia_desde": string | null,"guilda_id": string,"jogador_id": string,"missao_id": string
                  }
                  ComputedFields: never
                  Insert: {
                    "autonomia_desde"?: string | null,"guilda_id": string,"jogador_id": string,"missao_id": string
                  }
                  Update: {
                    "autonomia_desde"?: string | null,"guilda_id"?: string,"jogador_id"?: string,"missao_id"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "missoes_jogadores_jogador_id_guilda_id_fkey"
      columns: ["jogador_id","guilda_id"]
isOneToOne: false
      referencedRelation: "jogadores"
      referencedColumns: ["id","guilda_id"]
    },{
      foreignKeyName: "missoes_jogadores_jogador_id_guilda_id_fkey"
      columns: ["jogador_id","guilda_id"]
isOneToOne: false
      referencedRelation: "xp_por_habilidade"
      referencedColumns: ["jogador_id","guilda_id"]
    },{
      foreignKeyName: "missoes_jogadores_missao_id_guilda_id_fkey"
      columns: ["missao_id","guilda_id"]
isOneToOne: false
      referencedRelation: "missoes"
      referencedColumns: ["id","guilda_id"]
    }
                  ]
                },"missoes_por_mes": {
                  Row: {
                    "guilda_id": string,"jogador_id": string,"mes": string,"missoes": number
                  }
                  ComputedFields: never
                  Insert: {
                    "guilda_id": string,"jogador_id": string,"mes": string,"missoes": number
                  }
                  Update: {
                    "guilda_id"?: string,"jogador_id"?: string,"mes"?: string,"missoes"?: number
                  }
                  Relationships: [
                    {
      foreignKeyName: "missoes_por_mes_jogador_id_guilda_id_fkey"
      columns: ["jogador_id","guilda_id"]
isOneToOne: false
      referencedRelation: "jogadores"
      referencedColumns: ["id","guilda_id"]
    },{
      foreignKeyName: "missoes_por_mes_jogador_id_guilda_id_fkey"
      columns: ["jogador_id","guilda_id"]
isOneToOne: false
      referencedRelation: "xp_por_habilidade"
      referencedColumns: ["jogador_id","guilda_id"]
    }
                  ]
                },"novidades": {
                  Row: {
                    "criado_em": string,"guilda_id": string,"id": string,"jogador_id": string,"referencia_id": string | null,"texto": string,"tipo": Database["public"]['Enums']["tipo_novidade"],"vista_em": string | null
                  }
                  ComputedFields: never
                  Insert: {
                    "criado_em"?: string,"guilda_id": string,"id"?: string,"jogador_id": string,"referencia_id"?: string | null,"texto": string,"tipo": Database["public"]['Enums']["tipo_novidade"],"vista_em"?: string | null
                  }
                  Update: {
                    "criado_em"?: string,"guilda_id"?: string,"id"?: string,"jogador_id"?: string,"referencia_id"?: string | null,"texto"?: string,"tipo"?: Database["public"]['Enums']["tipo_novidade"],"vista_em"?: string | null
                  }
                  Relationships: [
                    {
      foreignKeyName: "novidades_guilda_id_fkey"
      columns: ["guilda_id"]
isOneToOne: false
      referencedRelation: "guildas"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "novidades_jogador_id_fkey"
      columns: ["jogador_id"]
isOneToOne: false
      referencedRelation: "jogadores"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "novidades_jogador_id_fkey"
      columns: ["jogador_id"]
isOneToOne: false
      referencedRelation: "xp_por_habilidade"
      referencedColumns: ["jogador_id"]
    }
                  ]
                },"ordem_do_dia": {
                  Row: {
                    "data": string,"guilda_id": string,"jogador_id": string,"ocorrencias": (string)[],"periodo": Database["public"]['Enums']["periodo_dia"]
                  }
                  ComputedFields: never
                  Insert: {
                    "data": string,"guilda_id": string,"jogador_id": string,"ocorrencias": (string)[],"periodo": Database["public"]['Enums']["periodo_dia"]
                  }
                  Update: {
                    "data"?: string,"guilda_id"?: string,"jogador_id"?: string,"ocorrencias"?: (string)[],"periodo"?: Database["public"]['Enums']["periodo_dia"]
                  }
                  Relationships: [
                    {
      foreignKeyName: "ordem_do_dia_jogador_id_guilda_id_fkey"
      columns: ["jogador_id","guilda_id"]
isOneToOne: false
      referencedRelation: "jogadores"
      referencedColumns: ["id","guilda_id"]
    },{
      foreignKeyName: "ordem_do_dia_jogador_id_guilda_id_fkey"
      columns: ["jogador_id","guilda_id"]
isOneToOne: false
      referencedRelation: "xp_por_habilidade"
      referencedColumns: ["jogador_id","guilda_id"]
    }
                  ]
                },"ordem_livre": {
                  Row: {
                    "criado_em": string,"guilda_id": string,"jogador_id": string,"periodo": Database["public"]['Enums']["periodo_dia"]
                  }
                  ComputedFields: never
                  Insert: {
                    "criado_em"?: string,"guilda_id": string,"jogador_id": string,"periodo": Database["public"]['Enums']["periodo_dia"]
                  }
                  Update: {
                    "criado_em"?: string,"guilda_id"?: string,"jogador_id"?: string,"periodo"?: Database["public"]['Enums']["periodo_dia"]
                  }
                  Relationships: [
                    {
      foreignKeyName: "ordem_livre_jogador_id_guilda_id_fkey"
      columns: ["jogador_id","guilda_id"]
isOneToOne: false
      referencedRelation: "jogadores"
      referencedColumns: ["id","guilda_id"]
    },{
      foreignKeyName: "ordem_livre_jogador_id_guilda_id_fkey"
      columns: ["jogador_id","guilda_id"]
isOneToOne: false
      referencedRelation: "xp_por_habilidade"
      referencedColumns: ["jogador_id","guilda_id"]
    }
                  ]
                },"pedidos_ajuda": {
                  Row: {
                    "criado_em": string,"escolha": number,"etapa": number | null,"guilda_id": string,"id": string,"jogador_id": string,"motivo": Database["public"]['Enums']["motivo_ajuda"],"ocorrencia_id": string,"recado_caminho": string | null,"recado_enviado_em": string | null,"respondido_em": string | null,"respondido_por": string | null,"resposta": string | null,"_recado_em_uso": boolean | null
                  }
                  ComputedFields: "_recado_em_uso"
                  Insert: {
                    "criado_em"?: string,"escolha"?: number,"etapa"?: number | null,"guilda_id": string,"id"?: string,"jogador_id": string,"motivo": Database["public"]['Enums']["motivo_ajuda"],"ocorrencia_id": string,"recado_caminho"?: string | null,"recado_enviado_em"?: string | null,"respondido_em"?: string | null,"respondido_por"?: string | null,"resposta"?: string | null
                  }
                  Update: {
                    "criado_em"?: string,"escolha"?: number,"etapa"?: number | null,"guilda_id"?: string,"id"?: string,"jogador_id"?: string,"motivo"?: Database["public"]['Enums']["motivo_ajuda"],"ocorrencia_id"?: string,"recado_caminho"?: string | null,"recado_enviado_em"?: string | null,"respondido_em"?: string | null,"respondido_por"?: string | null,"resposta"?: string | null
                  }
                  Relationships: [
                    {
      foreignKeyName: "pedidos_ajuda_jogador_id_guilda_id_fkey"
      columns: ["jogador_id","guilda_id"]
isOneToOne: false
      referencedRelation: "jogadores"
      referencedColumns: ["id","guilda_id"]
    },{
      foreignKeyName: "pedidos_ajuda_jogador_id_guilda_id_fkey"
      columns: ["jogador_id","guilda_id"]
isOneToOne: false
      referencedRelation: "xp_por_habilidade"
      referencedColumns: ["jogador_id","guilda_id"]
    },{
      foreignKeyName: "pedidos_ajuda_ocorrencia_id_fkey"
      columns: ["ocorrencia_id"]
isOneToOne: false
      referencedRelation: "missoes_dia"
      referencedColumns: ["id"]
    }
                  ]
                },"pedidos_loja": {
                  Row: {
                    "categoria": Database["public"]['Enums']["categoria_recompensa"],"guilda_id": string,"id": string,"jogador_id": string,"pedido_em": string,"preco": number,"recado": string | null,"recompensa_id": string,"resolvido_em": string | null,"resolvido_por": string | null,"status": Database["public"]['Enums']["status_pedido"],"titulo": string
                  }
                  ComputedFields: never
                  Insert: {
                    "categoria": Database["public"]['Enums']["categoria_recompensa"],"guilda_id": string,"id"?: string,"jogador_id": string,"pedido_em"?: string,"preco": number,"recado"?: string | null,"recompensa_id": string,"resolvido_em"?: string | null,"resolvido_por"?: string | null,"status"?: Database["public"]['Enums']["status_pedido"],"titulo": string
                  }
                  Update: {
                    "categoria"?: Database["public"]['Enums']["categoria_recompensa"],"guilda_id"?: string,"id"?: string,"jogador_id"?: string,"pedido_em"?: string,"preco"?: number,"recado"?: string | null,"recompensa_id"?: string,"resolvido_em"?: string | null,"resolvido_por"?: string | null,"status"?: Database["public"]['Enums']["status_pedido"],"titulo"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "pedidos_loja_recompensa_id_jogador_id_guilda_id_fkey"
      columns: ["recompensa_id","jogador_id","guilda_id"]
isOneToOne: false
      referencedRelation: "recompensas"
      referencedColumns: ["id","jogador_id","guilda_id"]
    }
                  ]
                },"pins_guardiao": {
                  Row: {
                    "atualizado_em": string,"pin_hash": string,"usuario_id": string
                  }
                  ComputedFields: never
                  Insert: {
                    "atualizado_em"?: string,"pin_hash": string,"usuario_id": string
                  }
                  Update: {
                    "atualizado_em"?: string,"pin_hash"?: string,"usuario_id"?: string
                  }
                  Relationships: [
                    
                  ]
                },"preferencias_jogador": {
                  Row: {
                    "alto_contraste": boolean,"guilda_id": string,"jogador_id": string,"menos_movimento": boolean,"modo_simples": boolean,"sons": boolean,"tamanho_letra": Database["public"]['Enums']["tamanho_letra"],"tema": Database["public"]['Enums']["tema_app"],"tipo_letra": Database["public"]['Enums']["tipo_letra"]
                  }
                  ComputedFields: never
                  Insert: {
                    "alto_contraste"?: boolean,"guilda_id": string,"jogador_id": string,"menos_movimento"?: boolean,"modo_simples"?: boolean,"sons"?: boolean,"tamanho_letra"?: Database["public"]['Enums']["tamanho_letra"],"tema"?: Database["public"]['Enums']["tema_app"],"tipo_letra"?: Database["public"]['Enums']["tipo_letra"]
                  }
                  Update: {
                    "alto_contraste"?: boolean,"guilda_id"?: string,"jogador_id"?: string,"menos_movimento"?: boolean,"modo_simples"?: boolean,"sons"?: boolean,"tamanho_letra"?: Database["public"]['Enums']["tamanho_letra"],"tema"?: Database["public"]['Enums']["tema_app"],"tipo_letra"?: Database["public"]['Enums']["tipo_letra"]
                  }
                  Relationships: [
                    {
      foreignKeyName: "preferencias_jogador_guilda_id_fkey"
      columns: ["guilda_id"]
isOneToOne: false
      referencedRelation: "guildas"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "preferencias_jogador_jogador_id_fkey"
      columns: ["jogador_id"]
isOneToOne: true
      referencedRelation: "jogadores"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "preferencias_jogador_jogador_id_fkey"
      columns: ["jogador_id"]
isOneToOne: true
      referencedRelation: "xp_por_habilidade"
      referencedColumns: ["jogador_id"]
    }
                  ]
                },"recompensas": {
                  Row: {
                    "atualizado_em": string | null,"atualizado_por": string | null,"categoria": Database["public"]['Enums']["categoria_recompensa"],"criado_em": string,"criado_por": string | null,"guilda_id": string,"id": string,"jogador_id": string,"limite": Database["public"]['Enums']["limite_trocas"],"pausada_em": string | null,"preco": number,"removida_em": string | null,"titulo": string,"_limite_atingido": boolean | null
                  }
                  ComputedFields: "_limite_atingido"
                  Insert: {
                    "atualizado_em"?: string | null,"atualizado_por"?: string | null,"categoria": Database["public"]['Enums']["categoria_recompensa"],"criado_em"?: string,"criado_por"?: string | null,"guilda_id": string,"id"?: string,"jogador_id": string,"limite"?: Database["public"]['Enums']["limite_trocas"],"pausada_em"?: string | null,"preco": number,"removida_em"?: string | null,"titulo": string
                  }
                  Update: {
                    "atualizado_em"?: string | null,"atualizado_por"?: string | null,"categoria"?: Database["public"]['Enums']["categoria_recompensa"],"criado_em"?: string,"criado_por"?: string | null,"guilda_id"?: string,"id"?: string,"jogador_id"?: string,"limite"?: Database["public"]['Enums']["limite_trocas"],"pausada_em"?: string | null,"preco"?: number,"removida_em"?: string | null,"titulo"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "recompensas_guilda_id_fkey"
      columns: ["guilda_id"]
isOneToOne: false
      referencedRelation: "guildas"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "recompensas_jogador_id_guilda_id_fkey"
      columns: ["jogador_id","guilda_id"]
isOneToOne: false
      referencedRelation: "jogadores"
      referencedColumns: ["id","guilda_id"]
    },{
      foreignKeyName: "recompensas_jogador_id_guilda_id_fkey"
      columns: ["jogador_id","guilda_id"]
isOneToOne: false
      referencedRelation: "xp_por_habilidade"
      referencedColumns: ["jogador_id","guilda_id"]
    }
                  ]
                },"semanas_geradas": {
                  Row: {
                    "gerada_em": string,"semana": string
                  }
                  ComputedFields: never
                  Insert: {
                    "gerada_em"?: string,"semana": string
                  }
                  Update: {
                    "gerada_em"?: string,"semana"?: string
                  }
                  Relationships: [
                    
                  ]
                },"sessoes_jogador": {
                  Row: {
                    "aparelho_id": string,"criado_em": string,"expira_em": string,"guilda_id": string,"id": string,"jogador_id": string
                  }
                  ComputedFields: never
                  Insert: {
                    "aparelho_id": string,"criado_em"?: string,"expira_em": string,"guilda_id": string,"id"?: string,"jogador_id": string
                  }
                  Update: {
                    "aparelho_id"?: string,"criado_em"?: string,"expira_em"?: string,"guilda_id"?: string,"id"?: string,"jogador_id"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "sessoes_jogador_aparelho_id_fkey"
      columns: ["aparelho_id"]
isOneToOne: true
      referencedRelation: "aparelhos"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "sessoes_jogador_guilda_id_fkey"
      columns: ["guilda_id"]
isOneToOne: false
      referencedRelation: "guildas"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "sessoes_jogador_jogador_id_fkey"
      columns: ["jogador_id"]
isOneToOne: false
      referencedRelation: "jogadores"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "sessoes_jogador_jogador_id_fkey"
      columns: ["jogador_id"]
isOneToOne: false
      referencedRelation: "xp_por_habilidade"
      referencedColumns: ["jogador_id"]
    }
                  ]
                },"sugestoes": {
                  Row: {
                    "criado_em": string,"guilda_id": string,"habilidade": string,"id": string,"jogador_id": string,"missao_id": string | null,"quando": Database["public"]['Enums']["quando_sugestao"],"recado": string | null,"respondido_em": string | null,"respondido_por": string | null,"status": Database["public"]['Enums']["status_sugestao"],"titulo": string
                  }
                  ComputedFields: never
                  Insert: {
                    "criado_em"?: string,"guilda_id": string,"habilidade": string,"id"?: string,"jogador_id": string,"missao_id"?: string | null,"quando": Database["public"]['Enums']["quando_sugestao"],"recado"?: string | null,"respondido_em"?: string | null,"respondido_por"?: string | null,"status"?: Database["public"]['Enums']["status_sugestao"],"titulo": string
                  }
                  Update: {
                    "criado_em"?: string,"guilda_id"?: string,"habilidade"?: string,"id"?: string,"jogador_id"?: string,"missao_id"?: string | null,"quando"?: Database["public"]['Enums']["quando_sugestao"],"recado"?: string | null,"respondido_em"?: string | null,"respondido_por"?: string | null,"status"?: Database["public"]['Enums']["status_sugestao"],"titulo"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "sugestoes_habilidade_fkey"
      columns: ["habilidade"]
isOneToOne: false
      referencedRelation: "habilidades"
      referencedColumns: ["codigo"]
    },{
      foreignKeyName: "sugestoes_habilidade_fkey"
      columns: ["habilidade"]
isOneToOne: false
      referencedRelation: "xp_por_habilidade"
      referencedColumns: ["habilidade"]
    },{
      foreignKeyName: "sugestoes_jogador_id_guilda_id_fkey"
      columns: ["jogador_id","guilda_id"]
isOneToOne: false
      referencedRelation: "jogadores"
      referencedColumns: ["id","guilda_id"]
    },{
      foreignKeyName: "sugestoes_jogador_id_guilda_id_fkey"
      columns: ["jogador_id","guilda_id"]
isOneToOne: false
      referencedRelation: "xp_por_habilidade"
      referencedColumns: ["jogador_id","guilda_id"]
    },{
      foreignKeyName: "sugestoes_missao_id_fkey"
      columns: ["missao_id"]
isOneToOne: false
      referencedRelation: "missoes"
      referencedColumns: ["id"]
    }
                  ]
                },"tentativas_acesso": {
                  Row: {
                    "atualizado_em": string,"bloqueado_ate": string | null,"chave": string,"erros": number
                  }
                  ComputedFields: never
                  Insert: {
                    "atualizado_em"?: string,"bloqueado_ate"?: string | null,"chave": string,"erros"?: number
                  }
                  Update: {
                    "atualizado_em"?: string,"bloqueado_ate"?: string | null,"chave"?: string,"erros"?: number
                  }
                  Relationships: [
                    
                  ]
                }
          }
          Views: {
            "xp_por_habilidade": {
                  Row: {
                    "guilda_id": string,"habilidade": string,"jogador_id": string,"xp_total": number
                  }
                  ComputedFields: never
                  Relationships: [
                    {
      foreignKeyName: "jogadores_guilda_id_fkey"
      columns: ["guilda_id"]
isOneToOne: false
      referencedRelation: "guildas"
      referencedColumns: ["id"]
    }
                  ]
                }
          }
          Functions: {
            "_aparelho_pelo_token":
{ Args: { "p_token": string }; Returns: {
              "conectado_por": string | null,
"criado_em": string,
"desconectado_em": string | null,
"guilda_id": string,
"id": string,
"nome": string,
"token_hash": string,
"ultimo_uso_em": string | null,
"uso": Database["public"]['Enums']["uso_aparelho"]
            }
                          SetofOptions: {
        from: "*"
        to: "aparelhos"
        isOneToOne: true
        isSetofReturn: false
      } },
"_avisar_guilda":
{ Args: { "p_autor": string,"p_guilda_id": string,"p_referencia"?: string,"p_texto": string,"p_titulo": string }; Returns: undefined
                           },
"_bloqueado_ate":
{ Args: { "p_chave": string }; Returns: string
                           },
"_casa_regra":
{ Args: { "p_data": string,"p_data_unica": string,"p_dias": (number)[],"p_repeticao": Database["public"]['Enums']["repeticao_missao"] }; Returns: boolean
                           },
"_combinado_do_guardiao":
{ Args: { "p_combinado_id": string }; Returns: {
              "alterado_em": string | null,
"alterado_por": string | null,
"consequencia": string | null,
"consequencia_antes": string | null,
"conversa_em": string | null,
"criado_em": string,
"criado_por": string | null,
"criterios_em": string | null,
"encerrado_em": string | null,
"encerrado_por": string | null,
"guilda_id": string,
"id": string,
"jogador_id": string,
"muda_em": string | null,
"pausado_em": string | null,
"pausado_por": string | null,
"rascunho_de": string | null,
"status": Database["public"]['Enums']["status_combinado"],
"titulo": string,
"titulo_antes": string | null,
"vale_desde": string | null
            }
                          SetofOptions: {
        from: "*"
        to: "combinados"
        isOneToOne: true
        isSetofReturn: false
      } },
"_conferir_chefe":
{ Args: { "p_jogador_id": string,"p_semana": string }; Returns: undefined
                           },
"_conferir_estrela":
{ Args: { "p_data": string,"p_jogador_id": string }; Returns: undefined
                           },
"_conferir_estudo":
{ Args: { "a": Omit<Database["public"]['Tables']["agenda_escolar"]['Row'], Database["public"]['Tables']["agenda_escolar"]['ComputedFields']>,"p_criar": boolean,"p_titulo_antigo": string }; Returns: undefined
                           },
"_conferir_medalhas":
{ Args: { "p_jogador_id": string }; Returns: undefined
                           },
"_contar_missoes":
{ Args: { "p_ate": string,"p_de": string,"p_jogador_id": string }; Returns: Json
                           },
"_criar_aparelho":
{ Args: { "p_conectado_por": string,"p_guilda_id": string,"p_nome": string,"p_uso": Database["public"]['Enums']["uso_aparelho"] }; Returns: Record<string, unknown>
                           },
"_criar_novidade":
{ Args: { "p_jogador_id": string,"p_referencia_id"?: string,"p_texto": string,"p_tipo": Database["public"]['Enums']["tipo_novidade"] }; Returns: string
                           },
"_devolver_moedas":
{ Args: { "p": Omit<Database["public"]['Tables']["pedidos_loja"]['Row'], Database["public"]['Tables']["pedidos_loja"]['ComputedFields']>,"p_autor": string }; Returns: undefined
                           },
"_dia_da_semana":
{ Args: { "p_data": string }; Returns: string
                           },
"_dica_do_guardiao":
{ Args: { "p_jogador_id": string,"p_missao_id": string,"p_titulo": string }; Returns: Json
                           },
"_do_periodo":
{ Args: { "p_jogador_id": string,"p_periodo": Database["public"]['Enums']["periodo_dia"] }; Returns: {
              "aprovado_em": string | null,
"aprovado_por": string | null,
"autonomia": boolean,
"confirmacao": Database["public"]['Enums']["confirmacao_missao"],
"contou_em": string | null,
"criado_em": string,
"data": string,
"devolvido_em": string | null,
"devolvido_por": string | null,
"elogiado_em": string | null,
"elogiado_por": string | null,
"escolha": number | null,
"feita_em": string | null,
"frase": string | null,
"guilda_id": string,
"habilidade": string,
"horario": string | null,
"icone": string,
"id": string,
"jogador_id": string,
"missao_id": string,
"moedas": number,
"periodo": Database["public"]['Enums']["periodo_dia"],
"prova_caminho": string | null,
"prova_enviada_em": string | null,
"recado_aprovacao": string | null,
"recado_devolucao": string | null,
"so_neste_dia": boolean,
"status": Database["public"]['Enums']["status_ocorrencia"],
"titulo": string,
"uma_vez": boolean,
"xp": number
            }[]
                          SetofOptions: {
        from: "*"
        to: "missoes_dia"
        isOneToOne: false
        isSetofReturn: true
      } },
"_email_logado":
{ Args: Record<PropertyKey, never>; Returns: string
                           },
"_encerrada":
{ Args: { "o": Omit<Database["public"]['Tables']["missoes_dia"]['Row'], Database["public"]['Tables']["missoes_dia"]['ComputedFields']>,"p_dia": string }; Returns: boolean
                           },
"_erro":
{ Args: { "p_chave": string,"p_texto": string }; Returns: undefined
                           },
"_etapas_validas":
{ Args: { "p_etapas": (string)[] }; Returns: boolean
                           },
"_exigir_email_confirmado":
{ Args: Record<PropertyKey, never>; Returns: string
                           },
"_exigir_guardiao_logado":
{ Args: Record<PropertyKey, never>; Returns: string
                           },
"_fim_janela":
{ Args: Record<PropertyKey, never>; Returns: string
                           },
"_guilda_do_jogador":
{ Args: Record<PropertyKey, never>; Returns: string
                           },
"_hash_token":
{ Args: { "p_token": string }; Returns: string
                           },
"_icones_validos":
{ Args: { "p_icones": (string)[] }; Returns: boolean
                           },
"_itens_em_uso":
{ Args: { "p_jogador_id": string }; Returns: Json
                           },
"_lancar_pontos":
{ Args: { "p_autor": string,"p_ocorrencia_id": string }; Returns: undefined
                           },
"_limite_atingido":
{ Args: { "r": Omit<Database["public"]['Tables']["recompensas"]['Row'], Database["public"]['Tables']["recompensas"]['ComputedFields']> }; Returns: boolean
                           },
"_limpar_erros":
{ Args: { "p_chave": string }; Returns: undefined
                           },
"_limpar_texto":
{ Args: { "p_texto": string }; Returns: string
                           },
"_missoes_dos_dias":
{ Args: { "p_ate": string,"p_de": string,"p_jogador_id": string }; Returns: {
              "dia": string,"feita": boolean,"horario": string,"icone": string,"id": string,"periodo": Database["public"]['Enums']["periodo_dia"],"situacao": string,"titulo": string
            }[]
                           },
"_normalizar_segredo":
{ Args: { "p_modo": Database["public"]['Enums']["modo_entrada"],"p_segredo": string }; Returns: string
                           },
"_opcoes_validas":
{ Args: { "p_opcoes": (string)[] }; Returns: boolean
                           },
"_para_baixar":
{ Args: { "p_linha": Json }; Returns: Json
                           },
"_pode_enviar_prova":
{ Args: { "p_caminho": string }; Returns: boolean
                           },
"_pode_ordenar":
{ Args: { "p_jogador_id": string,"p_periodo": Database["public"]['Enums']["periodo_dia"] }; Returns: boolean
                           },
"_pode_ver_prova":
{ Args: { "p_caminho": string }; Returns: boolean
                           },
"_preferencias_do_jogador":
{ Args: { "p_jogador_id": string }; Returns: Json
                           },
"_progresso_das_medalhas":
{ Args: { "p_jogador_id": string }; Returns: {
              "feitas": number,"medalha": string,"meta": number
            }[]
                           },
"_prova_em_uso":
{ Args: { "o": Omit<Database["public"]['Tables']["missoes_dia"]['Row'], Database["public"]['Tables']["missoes_dia"]['ComputedFields']> }; Returns: boolean
                           },
"_quando_e":
{ Args: { "p_data": string }; Returns: string
                           },
"_quem_fez":
{ Args: { "p_guilda_id": string,"p_usuario_id": string }; Returns: string
                           },
"_recado_em_uso":
{ Args: { "a": Omit<Database["public"]['Tables']["pedidos_ajuda"]['Row'], Database["public"]['Tables']["pedidos_ajuda"]['ComputedFields']> }; Returns: boolean
                           },
"_recompensa_do_guardiao":
{ Args: { "p_recompensa_id": string }; Returns: undefined
                           },
"_registrar_erro":
{ Args: { "p_chave": string,"p_limite": number }; Returns: Record<string, unknown>
                           },
"_resolver_alerta":
{ Args: { "p_categoria": Database["public"]['Enums']["categoria_alerta"],"p_referencia_id": string }; Returns: undefined
                           },
"_resolver_pedido":
{ Args: { "p_pedido_id": string,"p_recado": string,"p_status": Database["public"]['Enums']["status_pedido"] }; Returns: {
              "ja_estava_resolvido": boolean,"resolvido_em": string,"resolvido_por": string,"status": Database["public"]['Enums']["status_pedido"]
            }[]
                           },
"_resumir_jogador":
{ Args: { "p_corte": string,"p_jogador_id": string }; Returns: undefined
                           },
"_sessao_ativa":
{ Args: Record<PropertyKey, never>; Returns: boolean
                           },
"_sugestao_do_guardiao":
{ Args: { "p_sugestao_id": string }; Returns: {
              "criado_em": string,
"guilda_id": string,
"habilidade": string,
"id": string,
"jogador_id": string,
"missao_id": string | null,
"quando": Database["public"]['Enums']["quando_sugestao"],
"recado": string | null,
"respondido_em": string | null,
"respondido_por": string | null,
"status": Database["public"]['Enums']["status_sugestao"],
"titulo": string
            }
                          SetofOptions: {
        from: "*"
        to: "sugestoes"
        isOneToOne: true
        isSetofReturn: false
      } },
"_texto_da_acao":
{ Args: { "j": string,"p_acao": string,"t": string,"x": string }; Returns: string
                           },
"_texto_do_aviso":
{ Args: { "a": Omit<Database["public"]['Tables']["agenda_escolar"]['Row'], Database["public"]['Tables']["agenda_escolar"]['ComputedFields']> }; Returns: string
                           },
"_texto_do_lembrete":
{ Args: { "a": Omit<Database["public"]['Tables']["agenda_escolar"]['Row'], Database["public"]['Tables']["agenda_escolar"]['ComputedFields']> }; Returns: string
                           },
"_tirar_guardiao":
{ Args: { "p_guilda_id": string,"p_usuario_id": string }; Returns: undefined
                           },
"_uma_vez_concluida":
{ Args: { "p_missao_id": string }; Returns: boolean
                           },
"_vestir":
{ Args: { "p_item": string,"p_jogador_id": string }; Returns: undefined
                           },
"_vezes_sem_ajuda":
{ Args: { "p_jogador_id": string,"p_missao_id": string }; Returns: number
                           },
"abrir_bau":
{ Args: { "p_chefe_semana_id": string }; Returns: number
                           },
"aceitar_convite":
{ Args: { "p_codigo"?: string,"p_token"?: string }; Returns: string
                           },
"acompanhamento":
{ Args: { "p_guilda_id": string,"p_jogador_id"?: string,"p_semana"?: string }; Returns: Json
                           },
"agenda_da_guilda":
{ Args: { "p_guilda_id": string }; Returns: Json
                           },
"alertas_da_guilda":
{ Args: { "p_guilda_id": string }; Returns: Json
                           },
"apagar_dados_vencidos":
{ Args: Record<PropertyKey, never>; Returns: undefined
                           },
"aprovar_missao":
{ Args: { "p_ocorrencia_id": string,"p_recado"?: string }; Returns: {
              "aprovado_em": string,"aprovado_por": string,"ja_estava_aprovada": boolean
            }[]
                           },
"aprovar_sugestao":
{ Args: { "p_confirmacao"?: Database["public"]['Enums']["confirmacao_missao"],"p_data": string,"p_dificuldade": Database["public"]['Enums']["dificuldade_missao"],"p_icone"?: string,"p_moedas": number,"p_periodo": Database["public"]['Enums']["periodo_dia"],"p_recado"?: string,"p_sugestao_id": string }; Returns: string
                           },
"avisar_agenda":
{ Args: { "p_dia"?: string }; Returns: number
                           },
"cancelar_convite":
{ Args: { "p_convite_id": string }; Returns: undefined
                           },
"cancelar_pedido":
{ Args: { "p_pedido_id": string }; Returns: undefined
                           },
"chefe_da_semana":
{ Args: { "p_jogador_id": string,"p_semana"?: string }; Returns: {
              "bau_aberto": boolean,"chefe": string,"habilidade": string,"id": string,"missoes": number,"nome": string,"semana": string,"situacao": string,"vez": number,"vida": number,"vida_total": number
            }[]
                           },
"comprar_item":
{ Args: { "p_item": string }; Returns: number
                           },
"concluir_missao":
{ Args: { "p_frase"?: string,"p_ha_segundos"?: number,"p_ocorrencia_id": string,"p_prova"?: string }; Returns: Database["public"]['Enums']["status_ocorrencia"]
                           },
"conectar_aparelho":
{ Args: { "p_codigo": string,"p_nome": string }; Returns: {
              "aparelho_id": string,"guilda_id": string,"guilda_nome": string,"token": string
            }[]
                           },
"conferir_chave_rotina":
{ Args: { "p_chave": string }; Returns: boolean
                           },
"conferir_meu_pin":
{ Args: { "p_pin": string }; Returns: {
              "bloqueado_ate": string,"status": string,"tentativas_restantes": number
            }[]
                           },
"conta_para_chefe":
{ Args: { "o": Omit<Database["public"]['Tables']["missoes_dia"]['Row'], Database["public"]['Tables']["missoes_dia"]['ComputedFields']> }; Returns: boolean
                           },
"convidar_guardiao":
{ Args: { "p_email": string,"p_guilda_id": string,"p_papel": Database["public"]['Enums']["papel_guardiao"] }; Returns: {
              "codigo": string,"convite_id": string,"expira_em": string,"token": string
            }[]
                           },
"criar_guilda":
{ Args: { "p_nome": string,"p_papel": Database["public"]['Enums']["papel_guardiao"] }; Returns: string
                           },
"criar_lembretes":
{ Args: { "p_dia"?: string }; Returns: number
                           },
"dados_do_jogador":
{ Args: { "p_jogador_id": string }; Returns: Json
                           },
"definir_chefes":
{ Args: { "p_semana": string }; Returns: number
                           },
"definir_meu_pin":
{ Args: { "p_pin": string }; Returns: undefined
                           },
"definir_segredo_jogador":
{ Args: { "p_jogador_id": string,"p_segredo": string }; Returns: undefined
                           },
"deixar_para_depois":
{ Args: { "p_recado"?: string,"p_sugestao_id": string }; Returns: undefined
                           },
"descartar_rascunho":
{ Args: { "p_combinado_id": string }; Returns: undefined
                           },
"desconectar_aparelho":
{ Args: { "p_aparelho_id": string }; Returns: undefined
                           },
"devolver_missao":
{ Args: { "p_ocorrencia_id": string,"p_recado": string }; Returns: undefined
                           },
"eh_guardiao":
{ Args: { "p_guilda_id": string }; Returns: boolean
                           },
"elogiar_missao":
{ Args: { "p_ocorrencia_id": string,"p_recado": string }; Returns: undefined
                           },
"encerrar_combinado":
{ Args: { "p_combinado_id": string }; Returns: undefined
                           },
"entradas_para_avisar":
{ Args: Record<PropertyKey, never>; Returns: {
              "aparelho": string,"email": string,"entrou_em": string,"navegador": string,"nome_do_guardiao": string,"sessao_id": string
            }[]
                           },
"entrar_jogador":
{ Args: { "p_jogador_id": string,"p_segredo": string,"p_token": string }; Returns: {
              "bloqueado_ate": string,"expira_em": string,"sessao_id": string,"status": string,"tentativas_restantes": number
            }[]
                           },
"entregar_pedido":
{ Args: { "p_pedido_id": string }; Returns: {
              "ja_estava_resolvido": boolean,"resolvido_em": string,"resolvido_por": string,"status": Database["public"]['Enums']["status_pedido"]
            }[]
                           },
"escolher_opcao":
{ Args: { "p_ocorrencia_id": string,"p_opcao": number }; Returns: undefined
                           },
"estrela_do_dia":
{ Args: { "p_data"?: string,"p_jogador_id": string }; Returns: {
              "feitas": number,"feitas_no_dia": number,"ganhou": boolean,"meta": number,"total": number
            }[]
                           },
"excluir_guilda":
{ Args: { "p_guilda_id": string }; Returns: undefined
                           },
"excluir_jogador":
{ Args: { "p_jogador_id": string }; Returns: undefined
                           },
"excluir_minha_conta":
{ Args: { "p_senha"?: string }; Returns: {
              "bloqueado_ate": string,"status": string,"tentativas_restantes": number
            }[]
                           },
"gerar_codigo":
{ Args: { "p_tamanho"?: number }; Returns: string
                           },
"gerar_codigo_conexao":
{ Args: { "p_guilda_id": string }; Returns: {
              "codigo": string,"expira_em": string
            }[]
                           },
"gerar_ocorrencias":
{ Args: { "p_ate": string,"p_de": string,"p_missao_id": string,"p_permitir_passado"?: boolean }; Returns: number
                           },
"gerar_semana":
{ Args: { "p_segunda": string }; Returns: number
                           },
"guardiao_para_o_jogador":
{ Args: { "p_guilda_id": string,"p_usuario_id": string }; Returns: string
                           },
"historico_da_guilda":
{ Args: { "p_autor_id"?: string,"p_guilda_id": string,"p_limite"?: number }; Returns: Json
                           },
"hoje_sp":
{ Args: Record<PropertyKey, never>; Returns: string
                           },
"inicio_semana":
{ Args: { "p_data": string }; Returns: string
                           },
"ja_sei_fazer":
{ Args: { "p_jogador_id": string }; Returns: {
              "desde": string,"icone": string,"missao_id": string,"titulo": string
            }[]
                           },
"jogadores_do_aparelho":
{ Args: { "p_token": string }; Returns: {
              "estilo_heroi": Database["public"]['Enums']["estilo_heroi"],"id": string,"modo_entrada": Database["public"]['Enums']["modo_entrada"],"nome": string,"preferencias": Json,"tem_segredo": boolean,"versao": string
            }[]
                           },
"limpar_avisos_da_guilda":
{ Args: Record<PropertyKey, never>; Returns: number
                           },
"listar_meus_convites":
{ Args: Record<PropertyKey, never>; Returns: {
              "convidado_por_nome": string,"convite_id": string,"expira_em": string,"guilda_id": string,"guilda_nome": string,"papel": Database["public"]['Enums']["papel_guardiao"]
            }[]
                           },
"loja":
{ Args: Record<PropertyKey, never>; Returns: Json
                           },
"manter_combinado":
{ Args: { "p_combinado_id": string }; Returns: undefined
                           },
"marcar_alertas_lidos":
{ Args: { "p_ids": (string)[] }; Returns: number
                           },
"marcar_chefe_visto":
{ Args: { "p_chefe_semana_id": string }; Returns: undefined
                           },
"marcar_entrada_avisada":
{ Args: { "p_sessao_id": string }; Returns: undefined
                           },
"marcar_novidades_vistas":
{ Args: { "p_ids": (string)[] }; Returns: number
                           },
"meu_dia":
{ Args: Record<PropertyKey, never>; Returns: Json
                           },
"meu_diario":
{ Args: { "p_mes"?: string }; Returns: Json
                           },
"meu_email_confirmado":
{ Args: Record<PropertyKey, never>; Returns: string
                           },
"meu_extrato":
{ Args: { "p_semanas_atras"?: number }; Returns: Json
                           },
"meu_heroi":
{ Args: Record<PropertyKey, never>; Returns: Json
                           },
"meu_jogador_id":
{ Args: Record<PropertyKey, never>; Returns: string
                           },
"meus_combinados":
{ Args: Record<PropertyKey, never>; Returns: Json
                           },
"meus_dados":
{ Args: Record<PropertyKey, never>; Returns: Json
                           },
"minhas_conquistas":
{ Args: Record<PropertyKey, never>; Returns: Json
                           },
"minhas_ideias":
{ Args: Record<PropertyKey, never>; Returns: Json
                           },
"minhas_novidades":
{ Args: Record<PropertyKey, never>; Returns: {
              "criado_em": string,
"guilda_id": string,
"id": string,
"jogador_id": string,
"referencia_id": string | null,
"texto": string,
"tipo": Database["public"]['Enums']["tipo_novidade"],
"vista_em": string | null
            }[]
                          SetofOptions: {
        from: "*"
        to: "novidades"
        isOneToOne: false
        isSetofReturn: true
      } },
"minhas_preferencias":
{ Args: Record<PropertyKey, never>; Returns: Json
                           },
"moedas_por_dia":
{ Args: { "p_jogador_id": string }; Returns: number
                           },
"mudar_ordem":
{ Args: { "p_ocorrencias": (string)[],"p_periodo": Database["public"]['Enums']["periodo_dia"] }; Returns: undefined
                           },
"nivel_do_heroi":
{ Args: { "p_jogador_id": string }; Returns: {
              "numero": number,"titulo": string,"xp": number,"xp_do_proximo": number
            }[]
                           },
"nivel_do_xp":
{ Args: { "p_passo": number,"p_xp": number }; Returns: Record<string, unknown>
                           },
"pausar_combinado":
{ Args: { "p_combinado_id": string,"p_pausar"?: boolean }; Returns: undefined
                           },
"pausar_recompensa":
{ Args: { "p_pausar"?: boolean,"p_recompensa_id": string }; Returns: undefined
                           },
"pedir_ajuda":
{ Args: { "p_etapa"?: number,"p_motivo": Database["public"]['Enums']["motivo_ajuda"],"p_ocorrencia_id": string,"p_recado"?: string }; Returns: string
                           },
"pedir_aviso_de_entradas":
{ Args: Record<PropertyKey, never>; Returns: undefined
                           },
"pedir_limpeza_das_provas":
{ Args: Record<PropertyKey, never>; Returns: undefined
                           },
"pegar_entradas_para_avisar":
{ Args: { "p_limite"?: number }; Returns: {
              "aparelho": string,"email": string,"entrou_em": string,"navegador": string,"nome_do_guardiao": string,"sessao_id": string
            }[]
                           },
"pode_refazer":
{ Args: { "p_ocorrencia_id": string }; Returns: boolean
                           },
"prova_expirou":
{ Args: { "o": Omit<Database["public"]['Tables']["missoes_dia"]['Row'], Database["public"]['Tables']["missoes_dia"]['ComputedFields']> }; Returns: boolean
                           },
"provas_para_apagar":
{ Args: { "p_limite"?: number }; Returns: string[]
                           },
"quase_la":
{ Args: { "p_jogador_id": string }; Returns: {
              "de": number,"icone": string,"missao_id": string,"titulo": string,"vezes": number
            }[]
                           },
"quero_conversar":
{ Args: { "p_combinado_id": string }; Returns: undefined
                           },
"recusar_convite":
{ Args: { "p_convite_id": string }; Returns: undefined
                           },
"recusar_pedido":
{ Args: { "p_pedido_id": string,"p_recado": string }; Returns: {
              "ja_estava_resolvido": boolean,"resolvido_em": string,"resolvido_por": string,"status": Database["public"]['Enums']["status_pedido"]
            }[]
                           },
"reenviar_convite":
{ Args: { "p_convite_id": string }; Returns: {
              "codigo": string,"convite_id": string,"expira_em": string,"token": string
            }[]
                           },
"registrar_aparelho_guardiao":
{ Args: { "p_guilda_id": string,"p_nome": string,"p_uso": Database["public"]['Enums']["uso_aparelho"] }; Returns: {
              "aparelho_id": string,"token": string
            }[]
                           },
"registrar_entrada":
{ Args: { "p_nome"?: string,"p_token"?: string }; Returns: {
              "novo": boolean,"token": string
            }[]
                           },
"remover_agenda":
{ Args: { "p_item_id": string }; Returns: undefined
                           },
"remover_guardiao":
{ Args: { "p_guilda_id": string,"p_usuario_id": string }; Returns: undefined
                           },
"remover_missao":
{ Args: { "p_missao_id": string }; Returns: undefined
                           },
"remover_recompensa":
{ Args: { "p_recompensa_id": string }; Returns: undefined
                           },
"renovar_sessao_jogador":
{ Args: { "p_sessao_id": string,"p_token": string }; Returns: {
              "expira_em": string,"jogador_id": string
            }[]
                           },
"resolver_ajuda":
{ Args: { "p_pedido_id": string }; Returns: undefined
                           },
"responder_ajuda":
{ Args: { "p_pedido_id": string,"p_resposta": string }; Returns: undefined
                           },
"rotina_semanal":
{ Args: Record<PropertyKey, never>; Returns: number
                           },
"sair_da_guilda":
{ Args: { "p_guilda_id": string }; Returns: undefined
                           },
"sair_de_todos_os_aparelhos":
{ Args: Record<PropertyKey, never>; Returns: undefined
                           },
"sair_jogador":
{ Args: Record<PropertyKey, never>; Returns: undefined
                           },
"saldo_estrelas":
{ Args: { "p_jogador_id": string }; Returns: number
                           },
"saldo_moedas":
{ Args: { "p_jogador_id": string }; Returns: number
                           },
"salvar_agenda":
{ Args: { "p_aviso_dias"?: number,"p_data": string,"p_estudo"?: boolean,"p_guilda_id": string,"p_horario"?: string,"p_item_id"?: string,"p_jogadores": (string)[],"p_tipo": Database["public"]['Enums']["tipo_agenda"],"p_titulo": string }; Returns: string
                           },
"salvar_combinado":
{ Args: { "p_combinado_id"?: string,"p_consequencia": string,"p_criterios": (string)[],"p_guilda_id": string,"p_jogador_id": string,"p_mostrar_antes"?: boolean,"p_titulo": string }; Returns: string
                           },
"salvar_missao":
{ Args: { "p_autonomia"?: boolean,"p_confirmacao"?: Database["public"]['Enums']["confirmacao_missao"],"p_data_unica"?: string,"p_dias_semana"?: (number)[],"p_dificuldade"?: Database["public"]['Enums']["dificuldade_missao"],"p_etapas"?: (string)[],"p_guilda_id": string,"p_habilidade"?: string,"p_horario"?: string,"p_icone": string,"p_jogadores": (string)[],"p_minutos"?: number,"p_missao_id"?: string,"p_moedas"?: number,"p_opcoes"?: (string)[],"p_opcoes_icones"?: (string)[],"p_pedido"?: string,"p_periodo": Database["public"]['Enums']["periodo_dia"],"p_repeticao": Database["public"]['Enums']["repeticao_missao"],"p_so_neste_dia"?: boolean,"p_titulo": string }; Returns: string
                           },
"salvar_ordem_livre":
{ Args: { "p_guilda_id": string,"p_jogadores": (string)[],"p_periodo": Database["public"]['Enums']["periodo_dia"] }; Returns: undefined
                           },
"salvar_rascunho":
{ Args: { "p_consequencia"?: string,"p_guilda_id": string,"p_jogador_id": string,"p_rascunho_de"?: string,"p_titulo": string }; Returns: string
                           },
"salvar_recompensa":
{ Args: { "p_categoria": Database["public"]['Enums']["categoria_recompensa"],"p_guilda_id": string,"p_jogador_id": string,"p_limite"?: Database["public"]['Enums']["limite_trocas"],"p_preco": number,"p_recompensa_id"?: string,"p_titulo": string }; Returns: string
                           },
"sem_ajuda_da_missao":
{ Args: { "p_missao_id": string }; Returns: {
              "de": number,"jogador_id": string,"nome": string,"vezes": number
            }[]
                           },
"situacao_missao":
{ Args: { "o": Omit<Database["public"]['Tables']["missoes_dia"]['Row'], Database["public"]['Tables']["missoes_dia"]['ComputedFields']> }; Returns: string
                           },
"sugerir_missao":
{ Args: { "p_habilidade": string,"p_quando": Database["public"]['Enums']["quando_sugestao"],"p_titulo": string }; Returns: string
                           },
"tenho_pin":
{ Args: Record<PropertyKey, never>; Returns: boolean
                           },
"texto_do_motivo":
{ Args: { "p_motivo": Database["public"]['Enums']["motivo_ajuda"] }; Returns: string
                           },
"trocar_recompensa":
{ Args: { "p_preco": number,"p_recompensa_id": string }; Returns: string
                           },
"trocar_visual":
{ Args: { "p_estilo": Database["public"]['Enums']["estilo_heroi"] }; Returns: undefined
                           },
"usar_item":
{ Args: { "p_item": string,"p_usar": boolean }; Returns: undefined
                           },
"visao_geral":
{ Args: { "p_guilda_id": string }; Returns: Json
                           },
"xp_da_dificuldade":
{ Args: { "p": Database["public"]['Enums']["dificuldade_missao"] }; Returns: number
                           }
          }
          Enums: {
            "categoria_alerta": "ajuda"|"escola"|"loja"|"combinado"|"missao"|"guilda","categoria_recompensa": "diversao"|"comida"|"passeio"|"tela"|"amigos","confirmacao_missao": "na_hora"|"guardiao"|"foto"|"frase"|"audio","dificuldade_missao": "facil"|"media"|"dificil"|"desafio","estilo_heroi": "fofo"|"radical","faixa_idade": "6_8"|"9_10"|"11_13"|"14_18","limite_trocas": "sem_limite"|"semana"|"mes","modo_entrada": "figuras"|"pin","motivo_ajuda": "nao_sei_fazer"|"nao_acho"|"muito_dificil"|"nao_entendi"|"travei"|"falta_material"|"outra","papel_guardiao": "mae"|"pai"|"avo_fem"|"avo_masc"|"tia"|"tio"|"professora"|"professor"|"outro","periodo_dia": "manha"|"tarde"|"noite","quando_sugestao": "hoje"|"amanha"|"semana","repeticao_missao": "uma_vez"|"todo_dia"|"dias_semana","status_combinado": "rascunho"|"valendo"|"pausado"|"encerrado","status_convite": "pendente"|"aceito"|"recusado"|"cancelado","status_ocorrencia": "pendente"|"aguardando"|"devolvida"|"concluida","status_pedido": "aguardando"|"entregue"|"recusado"|"cancelado","status_sugestao": "esperando"|"virou_missao"|"para_depois","tamanho_letra": "padrao"|"grande"|"maior"|"maximo","tema_app": "claro"|"escuro","tipo_agenda": "prova"|"entrega"|"evento","tipo_lancamento": "missao"|"troca"|"troca_devolvida"|"saldo_anterior","tipo_lancamento_estrela": "dia"|"chefe"|"item","tipo_letra": "padrao"|"leituraFacil"|"dislexia","tipo_novidade": "missao_confirmada"|"missao_para_revisar"|"chefe_vencido"|"chefe_novo"|"pedido_entregue"|"pedido_recusado"|"ideia_aprovada"|"ideia_para_depois"|"combinado_novo"|"combinado_mudou"|"combinado_pausado"|"combinado_retomado"|"combinado_conversado"|"ajuda_respondida"|"missao_sozinho"|"lembrete_escola"|"medalha"|"elogio","uso_aparelho": "jogadores"|"so_meu"|"familia"
          }
          CompositeTypes: {
            [_ in never]: never
          }
        }
}

type DatabaseWithoutInternals = Omit<Database, '__InternalSupabase'>

type DefaultSchema = DatabaseWithoutInternals[Extract<keyof Database, "public">]

export type Tables<
  DefaultSchemaTableNameOrOptions extends
    | keyof (DefaultSchema["Tables"] & DefaultSchema["Views"])
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
        DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])
    : never = never
> = DefaultSchemaTableNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
      DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])[TableName] extends {
      Row: infer R
    }
    ? R
    : never
  : DefaultSchemaTableNameOrOptions extends keyof (DefaultSchema["Tables"] & DefaultSchema["Views"])
  ? (DefaultSchema["Tables"] & DefaultSchema["Views"])[DefaultSchemaTableNameOrOptions] extends {
      Row: infer R
    }
    ? R
    : never
  : never

export type TablesInsert<
  DefaultSchemaTableNameOrOptions extends
    | keyof DefaultSchema["Tables"]
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never = never
> = DefaultSchemaTableNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Insert: infer I
    }
    ? I
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
  ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
      Insert: infer I
    }
    ? I
    : never
  : never

export type TablesUpdate<
  DefaultSchemaTableNameOrOptions extends
    | keyof DefaultSchema["Tables"]
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never = never
> = DefaultSchemaTableNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Update: infer U
    }
    ? U
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
  ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
      Update: infer U
    }
    ? U
    : never
  : never

export type Enums<
  DefaultSchemaEnumNameOrOptions extends
    | keyof DefaultSchema["Enums"]
    | { schema: keyof DatabaseWithoutInternals },
  EnumName extends DefaultSchemaEnumNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"]
    : never = never
> = DefaultSchemaEnumNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"][EnumName]
  : DefaultSchemaEnumNameOrOptions extends keyof DefaultSchema["Enums"]
  ? DefaultSchema["Enums"][DefaultSchemaEnumNameOrOptions]
  : never

export type CompositeTypes<
  PublicCompositeTypeNameOrOptions extends
    | keyof DefaultSchema["CompositeTypes"]
    | { schema: keyof DatabaseWithoutInternals },
  CompositeTypeName extends PublicCompositeTypeNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"]
    : never = never
> = PublicCompositeTypeNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"][CompositeTypeName]
  : PublicCompositeTypeNameOrOptions extends keyof DefaultSchema["CompositeTypes"]
  ? DefaultSchema["CompositeTypes"][PublicCompositeTypeNameOrOptions]
  : never

export const Constants = {
  "graphql_public": {
          Enums: {
            
          }
        },"public": {
          Enums: {
            "categoria_alerta": ["ajuda", "escola", "loja", "combinado", "missao", "guilda"],"categoria_recompensa": ["diversao", "comida", "passeio", "tela", "amigos"],"confirmacao_missao": ["na_hora", "guardiao", "foto", "frase", "audio"],"dificuldade_missao": ["facil", "media", "dificil", "desafio"],"estilo_heroi": ["fofo", "radical"],"faixa_idade": ["6_8", "9_10", "11_13", "14_18"],"limite_trocas": ["sem_limite", "semana", "mes"],"modo_entrada": ["figuras", "pin"],"motivo_ajuda": ["nao_sei_fazer", "nao_acho", "muito_dificil", "nao_entendi", "travei", "falta_material", "outra"],"papel_guardiao": ["mae", "pai", "avo_fem", "avo_masc", "tia", "tio", "professora", "professor", "outro"],"periodo_dia": ["manha", "tarde", "noite"],"quando_sugestao": ["hoje", "amanha", "semana"],"repeticao_missao": ["uma_vez", "todo_dia", "dias_semana"],"status_combinado": ["rascunho", "valendo", "pausado", "encerrado"],"status_convite": ["pendente", "aceito", "recusado", "cancelado"],"status_ocorrencia": ["pendente", "aguardando", "devolvida", "concluida"],"status_pedido": ["aguardando", "entregue", "recusado", "cancelado"],"status_sugestao": ["esperando", "virou_missao", "para_depois"],"tamanho_letra": ["padrao", "grande", "maior", "maximo"],"tema_app": ["claro", "escuro"],"tipo_agenda": ["prova", "entrega", "evento"],"tipo_lancamento": ["missao", "troca", "troca_devolvida", "saldo_anterior"],"tipo_lancamento_estrela": ["dia", "chefe", "item"],"tipo_letra": ["padrao", "leituraFacil", "dislexia"],"tipo_novidade": ["missao_confirmada", "missao_para_revisar", "chefe_vencido", "chefe_novo", "pedido_entregue", "pedido_recusado", "ideia_aprovada", "ideia_para_depois", "combinado_novo", "combinado_mudou", "combinado_pausado", "combinado_retomado", "combinado_conversado", "ajuda_respondida", "missao_sozinho", "lembrete_escola", "medalha", "elogio"],"uso_aparelho": ["jogadores", "so_meu", "familia"]
          }
        }
} as const
