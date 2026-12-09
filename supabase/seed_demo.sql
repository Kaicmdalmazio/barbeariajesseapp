-- DADOS DE DEMONSTRAÇÃO. Substitua pelos profissionais reais antes de produção.
-- Execute após a migration 202612090001_auth_agenda.sql se quiser testar o fluxo.
insert into public.barbeiros (id, nome, especialidade) values
  ('carlos', 'Carlos Silva', 'Especialista em degradê e cortes modernos'),
  ('pedro', 'Pedro Santos', 'Especialista em barba e acabamento'),
  ('lucas', 'Lucas Oliveira', 'Especialista em cortes clássicos')
on conflict (id) do nothing;

insert into public.servicos
  (id, nome, descricao, preco, duracao_minutos, ids_componentes) values
  ('corte', 'Corte de Cabelo', 'Corte tradicional ou degradê', 35, 40, '{}'),
  ('barba', 'Barba', 'Modelagem e acabamento', 25, 20, '{}'),
  ('combo_corte_barba', 'Corte + Barba', 'Combo completo', 55, 60,
    '{corte,barba}'),
  ('sobrancelha', 'Sobrancelha', 'Limpeza e acabamento', 15, 15, '{}'),
  ('pigmentacao', 'Pigmentação', 'Pigmentação capilar', 20, 20, '{}')
on conflict (id) do nothing;

insert into public.barbeiro_servicos (barbeiro_id, servico_id) values
  ('carlos', 'corte'), ('carlos', 'barba'),
  ('carlos', 'sobrancelha'), ('carlos', 'pigmentacao'),
  ('pedro', 'corte'), ('pedro', 'barba'), ('pedro', 'sobrancelha'),
  ('lucas', 'corte'), ('lucas', 'sobrancelha')
on conflict do nothing;
