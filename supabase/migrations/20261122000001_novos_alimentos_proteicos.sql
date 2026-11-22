-- Novos alimentos da lista de proteínas (pedido da Nutri Gisele, 22/11/2026).
-- ADITIVA e idempotente: só insere o que ainda não existe ativo com o mesmo nome;
-- não altera nem desativa nenhum alimento existente. Pode ser executada mais de uma vez.
-- Padrão dos itens atuais: mesmas colunas do item "Queijo Minas" (categoria
-- "Proteínas", source_type manual_authorized, calorias 0), trocando apenas
-- nome, proteína por 100 g e referência da fonte.

begin;

with novos (display_name, protein, fonte) as (
  values
    ('Queijo Muçarela (Mussarela)',            22.6, 'TACO'),
    ('Queijo Parmesão / Queijo Ralado',        35.6, 'TACO'),
    ('Queijo de Búfala (Muçarela de Búfala)',  18.0, 'média de rótulos'),
    ('Queijo Cottage',                         11.0, 'média de rótulos'),
    ('Creme de Ricota',                         8.0, 'média de rótulos'),
    ('Ricota',                                 12.6, 'TACO'),
    ('Iogurte Natural Integral',                4.1, 'TACO'),
    ('Carne de Panela (Acém Cozido)',          27.3, 'TACO'),
    ('Sardinha Assada',                        32.2, 'TACO')
),
modelo as (
  select * from public.food_catalog
  where display_name = 'Queijo Minas' and is_active
  limit 1
)
insert into public.food_catalog (
  name, display_name, taco_name, brand, category, preparation,
  protein_per_100g, calories_per_100g, fat_per_100g, carbohydrate_per_100g,
  fiber_per_100g, sodium_mg_per_100g, default_serving_g, serving_label,
  source_type, source_reference, taco_code, source_flags, added_by, is_active
)
select
  n.display_name, n.display_name, null, null, m.category, m.preparation,
  n.protein, m.calories_per_100g, m.fat_per_100g, m.carbohydrate_per_100g,
  m.fiber_per_100g, m.sodium_mg_per_100g, null, null,
  m.source_type, 'Lista da Nutri Gisele (22/11/2026)', null,
  jsonb_build_object('fonte_informada', n.fonte), m.added_by, true
from novos n
cross join modelo m
where not exists (
  select 1 from public.food_catalog f
  where f.is_active and public.normalize_search(f.display_name) = public.normalize_search(n.display_name)
);

-- Conferência: os 9 itens precisam estar ativos, uma única vez cada.
do $$
declare n integer;
begin
  select count(*) into n from public.food_catalog
  where is_active and display_name in (
    'Queijo Muçarela (Mussarela)', 'Queijo Parmesão / Queijo Ralado',
    'Queijo de Búfala (Muçarela de Búfala)', 'Queijo Cottage', 'Creme de Ricota',
    'Ricota', 'Iogurte Natural Integral', 'Carne de Panela (Acém Cozido)', 'Sardinha Assada'
  );
  if n <> 9 then
    raise exception 'Esperado 9 novos alimentos ativos, encontrado %', n;
  end if;
end $$;

commit;
