-- Estat3.00 reservation lock. Paste this whole file into Supabase > SQL Editor > Run.

create table if not exists plots (
  id          text primary key,
  kind        text not null default 'demo' check (kind in ('demo','jury')),
  label       text not null,
  holder      text,
  held_until  timestamptz,
  created_at  timestamptz not null default now()
);

create table if not exists attempts (
  id       bigint generated always as identity primary key,
  plot_id  text not null references plots(id),
  buyer    text not null,
  outcome  text not null check (outcome in ('reserved','refused','already_yours')),
  at       timestamptz not null default now()
);

alter table plots    enable row level security;
alter table attempts enable row level security;

drop policy if exists "public read plots" on plots;
drop policy if exists "public read attempts" on attempts;
create policy "public read plots"    on plots    for select to anon, authenticated using (true);
create policy "public read attempts" on attempts for select to anon, authenticated using (true);

revoke insert, update, delete, truncate on plots, attempts from anon, authenticated;
grant select on plots, attempts to anon, authenticated;

create or replace view plot_status with (security_invoker = true) as
select
  id     as plot_id,
  kind,
  label,
  holder,
  (held_until is not null and held_until > now())                    as held,
  greatest(0, ceil(extract(epoch from (held_until - now()))))::int   as seconds_left
from plots;

revoke insert, update, delete on plot_status from anon, authenticated;
grant select on plot_status to anon, authenticated;

create or replace function reserve_plot(p_plot text, p_buyer text)
returns table (outcome text, seconds_left int, holder text)
language plpgsql
security definer
set search_path = public
as $$
#variable_conflict use_column
declare
  v_holder  text;
  v_until   timestamptz;
  v_outcome text;
begin
  if p_plot is null or p_buyer is null or length(p_plot) > 64 or length(p_buyer) > 64 then
    raise exception 'bad input';
  end if;

  insert into plots (id, kind, label)
  values (p_plot, 'demo', 'Plot ' || upper(right(p_plot, 4)))
  on conflict (id) do nothing;

  update plots
     set holder = p_buyer,
         held_until = now() + interval '60 seconds'
   where id = p_plot
     and (held_until is null or held_until <= now())
  returning plots.holder, plots.held_until into v_holder, v_until;

  if found then
    v_outcome := 'reserved';
  else
    select plots.holder, plots.held_until into v_holder, v_until
      from plots where plots.id = p_plot;
    if v_holder = p_buyer then
      v_outcome := 'already_yours';
    else
      v_outcome := 'refused';
    end if;
  end if;

  insert into attempts (plot_id, buyer, outcome) values (p_plot, p_buyer, v_outcome);

  return query
    select v_outcome,
           greatest(0, ceil(extract(epoch from (v_until - now()))))::int,
           v_holder;
end;
$$;

revoke all on function reserve_plot(text, text) from public;
grant execute on function reserve_plot(text, text) to anon, authenticated;

insert into plots (id, kind, label) values ('jury', 'jury', 'Jury plot')
on conflict (id) do nothing;

alter publication supabase_realtime add table attempts;
alter publication supabase_realtime add table plots;
