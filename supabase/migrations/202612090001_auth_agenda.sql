-- Execute no projeto Supabase antes de habilitar SUPABASE_URL no aplicativo.
create extension if not exists btree_gist;
create schema if not exists private;

create table if not exists public.perfis (
  id uuid primary key references auth.users(id) on delete cascade,
  nome text not null default '',
  telefone text not null default '',
  papel text not null default 'cliente' check (papel in ('cliente', 'administrador'))
);

create function private.criar_perfil()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  insert into public.perfis (id, nome, telefone)
  values (new.id, coalesce(new.raw_user_meta_data ->> 'nome', ''),
          coalesce(new.raw_user_meta_data ->> 'telefone', ''));
  return new;
end;
$$;

create trigger perfil_apos_cadastro
after insert on auth.users for each row execute function private.criar_perfil();

create function private.eh_administrador()
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.perfis
    where id = (select auth.uid()) and papel = 'administrador'
  );
$$;

create table public.barbeiros (
  id text primary key,
  nome text not null,
  especialidade text not null default '',
  telefone text not null default '',
  ativo boolean not null default true
);

create table public.servicos (
  id text primary key,
  nome text not null,
  descricao text not null default '',
  preco numeric(10,2) not null check (preco >= 0),
  duracao_minutos integer not null check (duracao_minutos > 0),
  ids_componentes text[] not null default '{}',
  ativo boolean not null default true
);

create table public.barbeiro_servicos (
  barbeiro_id text not null references public.barbeiros(id),
  servico_id text not null references public.servicos(id),
  primary key (barbeiro_id, servico_id)
);

create table public.agendamentos (
  id uuid primary key default gen_random_uuid(),
  cliente_id uuid not null references public.perfis(id),
  barbeiro_id text not null references public.barbeiros(id),
  servico_ids text[] not null check (cardinality(servico_ids) > 0),
  inicio timestamptz not null,
  fim timestamptz not null,
  preco_total numeric(10,2) not null check (preco_total >= 0),
  status text not null default 'confirmado'
    check (status in ('confirmado', 'cancelado', 'concluido')),
  criado_em timestamptz not null default now(),
  check (fim > inicio),
  constraint barbeiro_sem_sobreposicao exclude using gist (
    barbeiro_id with =,
    tstzrange(inicio, fim, '[)') with &&
  ) where (status <> 'cancelado')
);

create table public.avaliacoes (
  agendamento_id uuid primary key references public.agendamentos(id),
  nota integer not null check (nota between 1 and 5),
  criado_em timestamptz not null default now()
);

create index agendamentos_cliente_inicio_idx
  on public.agendamentos(cliente_id, inicio desc);
create index agendamentos_barbeiro_inicio_idx
  on public.agendamentos(barbeiro_id, inicio);

alter table public.perfis enable row level security;
alter table public.barbeiros enable row level security;
alter table public.servicos enable row level security;
alter table public.barbeiro_servicos enable row level security;
alter table public.agendamentos enable row level security;
alter table public.avaliacoes enable row level security;

revoke all on public.perfis, public.barbeiros, public.servicos,
  public.barbeiro_servicos, public.agendamentos from anon, authenticated;
revoke all on public.avaliacoes from anon, authenticated;
grant select on public.perfis, public.barbeiros, public.servicos,
  public.barbeiro_servicos, public.agendamentos to authenticated;
grant update (nome, telefone) on public.perfis to authenticated;
grant usage on schema private to authenticated;
grant execute on function private.eh_administrador() to authenticated;

create policy perfil_visivel on public.perfis for select to authenticated
  using (id = (select auth.uid()) or (select private.eh_administrador()));
create policy perfil_editavel on public.perfis for update to authenticated
  using (id = (select auth.uid())) with check (id = (select auth.uid()));
create policy barbeiros_visiveis on public.barbeiros for select to authenticated
  using (true);
create policy servicos_visiveis on public.servicos for select to authenticated
  using (true);
create policy capacidades_visiveis on public.barbeiro_servicos for select to authenticated
  using (true);
create policy agendamentos_visiveis on public.agendamentos for select to authenticated
  using (cliente_id = (select auth.uid()) or (select private.eh_administrador()));

-- Retorna apenas intervalos ocupados; dados do cliente não são expostos.
create function public.listar_ocupacao(p_barbeiro_id text, p_dia date)
returns table (inicio timestamptz, fim timestamptz)
language sql stable security definer set search_path = '' as $$
  select a.inicio, a.fim from public.agendamentos a
  where a.barbeiro_id = p_barbeiro_id
    and a.status <> 'cancelado'
    and (a.inicio at time zone 'America/Sao_Paulo')::date = p_dia;
$$;

-- Recalcula preço/duração e deixa a restrição do banco resolver disputas.
create function public.criar_agendamento(
  p_barbeiro_id text, p_servico_ids text[], p_inicio timestamptz
) returns public.agendamentos
language plpgsql security definer set search_path = '' as $$
declare
  v_qtd integer;
  v_preco numeric(10,2);
  v_duracao integer;
  v_basicos text[];
  v_inicio_local timestamp;
  v_fim_local timestamp;
  v_reserva public.agendamentos;
begin
  if auth.uid() is null then raise exception 'Autenticação necessária'; end if;
  if not exists (select 1 from public.perfis
                 where id = auth.uid() and papel = 'cliente') then
    raise exception 'Somente clientes podem agendar';
  end if;
  if not exists (select 1 from public.barbeiros where id = p_barbeiro_id and ativo)
    then raise exception 'Barbeiro indisponível'; end if;
  if p_servico_ids is null or cardinality(p_servico_ids) = 0
    then raise exception 'Selecione um serviço'; end if;

  select count(*), sum(preco), sum(duracao_minutos)
    into v_qtd, v_preco, v_duracao
    from public.servicos where id = any(p_servico_ids) and ativo;
  if v_qtd <> cardinality(p_servico_ids) then
    raise exception 'Serviço inexistente, inativo ou repetido';
  end if;

  select array_agg(componente) into v_basicos
  from public.servicos s,
       lateral unnest(case when cardinality(s.ids_componentes) = 0
         then array[s.id] else s.ids_componentes end) componente
  where s.id = any(p_servico_ids);
  if cardinality(v_basicos) <>
     (select count(distinct item) from unnest(v_basicos) item) then
    raise exception 'Combinação contém serviço repetido';
  end if;
  if exists (
    select 1 from unnest(v_basicos) item
    where not exists (
      select 1 from public.barbeiro_servicos bs
      where bs.barbeiro_id = p_barbeiro_id and bs.servico_id = item
    )
  ) then raise exception 'Barbeiro não realiza todos os serviços'; end if;

  if p_inicio <= now() or extract(minute from p_inicio) % 15 <> 0
     or extract(second from p_inicio) <> 0 then
    raise exception 'Horário inválido';
  end if;
  v_inicio_local := p_inicio at time zone 'America/Sao_Paulo';
  v_fim_local := (p_inicio + make_interval(mins => v_duracao))
    at time zone 'America/Sao_Paulo';
  if extract(isodow from v_inicio_local) = 7
     or v_inicio_local::date <> v_fim_local::date
     or v_inicio_local::time < time '09:00'
     or v_fim_local::time > case
       when extract(isodow from v_inicio_local) = 6
         then time '14:00' else time '18:00' end then
    raise exception 'Fora do horário de atendimento';
  end if;

  insert into public.agendamentos
    (cliente_id, barbeiro_id, servico_ids, inicio, fim, preco_total)
  values (auth.uid(), p_barbeiro_id, p_servico_ids, p_inicio,
          p_inicio + make_interval(mins => v_duracao), v_preco)
  returning * into v_reserva;
  return v_reserva;
end;
$$;

create function public.cancelar_agendamento(p_id uuid)
returns boolean language plpgsql security definer set search_path = '' as $$
begin
  update public.agendamentos set status = 'cancelado'
  where id = p_id and cliente_id = auth.uid()
    and status = 'confirmado' and inicio > now();
  return found;
end;
$$;

create function public.avaliacao_pendente(p_barbeiro_id text)
returns uuid language sql stable security definer set search_path = '' as $$
  select a.id from public.agendamentos a
  where a.cliente_id = auth.uid() and a.barbeiro_id = p_barbeiro_id
    and a.status <> 'cancelado' and a.fim <= now()
    and not exists (select 1 from public.avaliacoes v
                    where v.agendamento_id = a.id)
  order by a.fim desc limit 1;
$$;

create function public.media_avaliacao(p_barbeiro_id text)
returns numeric language sql stable security definer set search_path = '' as $$
  select avg(v.nota) from public.avaliacoes v
  join public.agendamentos a on a.id = v.agendamento_id
  where a.barbeiro_id = p_barbeiro_id;
$$;

create function public.avaliar_agendamento(p_agendamento_id uuid, p_nota integer)
returns boolean language plpgsql security definer set search_path = '' as $$
begin
  if p_nota not between 1 and 5 then return false; end if;
  insert into public.avaliacoes (agendamento_id, nota)
  select a.id, p_nota from public.agendamentos a
  where a.id = p_agendamento_id and a.cliente_id = auth.uid()
    and a.status <> 'cancelado' and a.fim <= now()
  on conflict (agendamento_id) do nothing;
  return found;
end;
$$;

revoke all on function public.listar_ocupacao(text,date) from public;
revoke all on function public.criar_agendamento(text,text[],timestamptz) from public;
revoke all on function public.cancelar_agendamento(uuid) from public;
grant execute on function public.listar_ocupacao(text,date) to authenticated;
grant execute on function public.criar_agendamento(text,text[],timestamptz) to authenticated;
grant execute on function public.cancelar_agendamento(uuid) to authenticated;
revoke all on function public.avaliacao_pendente(text) from public;
revoke all on function public.media_avaliacao(text) from public;
revoke all on function public.avaliar_agendamento(uuid,integer) from public;
grant execute on function public.avaliacao_pendente(text) to authenticated;
grant execute on function public.media_avaliacao(text) to authenticated;
grant execute on function public.avaliar_agendamento(uuid,integer) to authenticated;
