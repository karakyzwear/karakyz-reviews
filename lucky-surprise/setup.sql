-- KARAKYZ WEAR Lucky Surprise — Supabase setup
-- Run this whole file in Supabase SQL Editor before issuing QR cards.
-- Default prize weights below are SAMPLE values (sum 100). Adjust them before launch.

create extension if not exists pgcrypto;

create table if not exists public.lucky_prizes (
  id text primary key,
  title_ky text not null,
  title_ru text not null,
  weight integer not null check (weight >= 0),
  active boolean not null default true,
  sort_order integer not null unique
);

insert into public.lucky_prizes (id,title_ky,title_ru,weight,sort_order) values
('discount5','5% арзандатуу','Скидка 5%',30,1),
('discount10','10% арзандатуу','Скидка 10%',20,2),
('discount15','15% арзандатуу','Скидка 15%',8,3),
('gift','Белек','Подарок',10,4),
('surprise','Атайын сюрприз','Особенный сюрприз',8,5),
('bonus','Кийинки сатып алууга бонус','Бонус на следующую покупку',8,6),
('compliment','Кичинекей комплимент','Маленький комплимент',5,7),
('vip','VIP артыкчылык','VIP-привилегия',3,8),
('packaging','Белек кутуча','Подарочная упаковка',8,9)
on conflict (id) do nothing;

create table if not exists public.lucky_cards (
  code text primary key,
  created_at timestamptz not null default now(),
  used_at timestamptz,
  selected_slot integer check (selected_slot between 1 and 9),
  prize_id text references public.lucky_prizes(id),
  promo_code text unique
);

alter table public.lucky_prizes enable row level security;
alter table public.lucky_cards enable row level security;
revoke all on public.lucky_prizes from anon, authenticated;
revoke all on public.lucky_cards from anon, authenticated;

create or replace function public.redeem_lucky_card(p_code text, p_selected_slot integer)
returns jsonb
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  v_card public.lucky_cards%rowtype;
  v_prize public.lucky_prizes%rowtype;
  v_total integer;
  v_roll integer;
  v_promo text;
begin
  if p_code is null or length(p_code) < 24 or p_selected_slot not between 1 and 9 then
    return jsonb_build_object('status','invalid');
  end if;

  select * into v_card from public.lucky_cards where code = p_code for update;
  if not found then
    return jsonb_build_object('status','invalid');
  end if;

  if v_card.used_at is not null then
    return jsonb_build_object('status','used');
  end if;

  select coalesce(sum(weight),0) into v_total
  from public.lucky_prizes where active = true and weight > 0;
  if v_total <= 0 then
    raise exception 'No active prizes configured';
  end if;

  v_roll := floor(random() * v_total)::integer + 1;

  select * into v_prize
  from (
    select p.*, sum(p.weight) over (order by p.sort_order) as cumulative_weight
    from public.lucky_prizes p
    where p.active = true and p.weight > 0
  ) weighted
  where cumulative_weight >= v_roll
  order by cumulative_weight
  limit 1;

  v_promo := upper(substr(encode(gen_random_bytes(6),'hex'),1,10));

  update public.lucky_cards
  set used_at = now(), selected_slot = p_selected_slot,
      prize_id = v_prize.id, promo_code = v_promo
  where code = p_code;

  return jsonb_build_object(
    'status','success',
    'prize_id',v_prize.id,
    'promo_code',v_promo,
    'selected_slot',p_selected_slot
  );
end;
$$;

revoke all on function public.redeem_lucky_card(text,integer) from public;
grant execute on function public.redeem_lucky_card(text,integer) to anon, authenticated;

-- Create 100 unique QR card tokens (run once; repeat with a larger count if needed).
insert into public.lucky_cards(code)
select encode(gen_random_bytes(16),'hex')
from generate_series(1,100);

-- Export this result as CSV and create one QR code per row.
select
  code,
  'https://karakyzwear.github.io/karakyz-reviews/lucky-surprise/?card=' || code as qr_url
from public.lucky_cards
where used_at is null
order by created_at desc;
