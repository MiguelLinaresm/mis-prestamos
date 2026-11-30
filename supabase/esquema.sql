-- =====================================================================
--  Mis Préstamos — base de datos para renta mensual
--  Pega TODO este archivo en Supabase > SQL Editor > New query > Run
-- =====================================================================

-- ---------- Tablas ----------
create table if not exists public.cuentas (
  id            uuid primary key references auth.users(id) on delete cascade,
  email         text,
  nombre        text,
  telefono      text,
  activo_hasta  timestamptz not null default (now() + interval '7 days'),  -- prueba gratis
  suspendida    boolean not null default false,
  es_admin      boolean not null default false,
  nota          text,
  creada        timestamptz not null default now()
);

create table if not exists public.libretas (
  user_id     uuid primary key references auth.users(id) on delete cascade,
  datos       jsonb not null default '{}'::jsonb,
  actualizada timestamptz not null default now()
);

create table if not exists public.pagos_suscripcion (
  id       bigserial primary key,
  user_id  uuid not null references auth.users(id) on delete cascade,
  monto    numeric(10,2) not null default 0,
  meses    int not null,
  fecha    timestamptz not null default now(),
  nota     text
);

-- Permisos de la API (las reglas RLS de abajo deciden qué fila puede ver cada quien)
grant usage on schema public to anon, authenticated;
grant select, update on public.cuentas to authenticated;
grant select, insert, update on public.libretas to authenticated;
grant select on public.pagos_suscripcion to authenticated;

alter table public.cuentas           enable row level security;
alter table public.libretas          enable row level security;
alter table public.pagos_suscripcion enable row level security;

-- ---------- Funciones de ayuda ----------
create or replace function public.es_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce((select es_admin from public.cuentas where id = auth.uid()), false)
$$;

create or replace function public.cuenta_activa() returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce((select activo_hasta > now() and not suspendida
                   from public.cuentas where id = auth.uid()), false)
$$;

-- Crea la cuenta (con 7 días de prueba) cuando alguien se registra
create or replace function public.nueva_cuenta() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.cuentas (id, email, nombre, telefono)
  values (new.id, new.email,
          new.raw_user_meta_data->>'nombre',
          new.raw_user_meta_data->>'telefono')
  on conflict (id) do nothing;
  return new;
end $$;

drop trigger if exists al_registrarse on auth.users;
create trigger al_registrarse after insert on auth.users
  for each row execute function public.nueva_cuenta();

-- ---------- Reglas de acceso (RLS) ----------
-- cuentas: cada quien ve la suya; el admin ve y cambia todas.
drop policy if exists cuentas_ver on public.cuentas;
create policy cuentas_ver on public.cuentas for select
  using (id = auth.uid() or public.es_admin());

drop policy if exists cuentas_admin on public.cuentas;
create policy cuentas_admin on public.cuentas for update
  using (public.es_admin()) with check (public.es_admin());

-- libretas: cada quien lee la suya siempre (para poder respaldar),
-- pero solo puede GUARDAR si su suscripción está activa.
drop policy if exists libreta_ver on public.libretas;
create policy libreta_ver on public.libretas for select
  using (user_id = auth.uid());

drop policy if exists libreta_crear on public.libretas;
create policy libreta_crear on public.libretas for insert
  with check (user_id = auth.uid() and public.cuenta_activa());

drop policy if exists libreta_guardar on public.libretas;
create policy libreta_guardar on public.libretas for update
  using (user_id = auth.uid() and public.cuenta_activa())
  with check (user_id = auth.uid() and public.cuenta_activa());

-- pagos de suscripción: el cliente ve los suyos; el admin todos.
drop policy if exists pagos_ver on public.pagos_suscripcion;
create policy pagos_ver on public.pagos_suscripcion for select
  using (user_id = auth.uid() or public.es_admin());

-- ---------- Acciones del administrador ----------
-- Agrega meses a una cuenta y registra el pago.
create or replace function public.extender(p_user uuid, p_meses int, p_monto numeric, p_nota text default null)
returns timestamptz
language plpgsql security definer set search_path = public as $$
declare nueva timestamptz;
begin
  if not public.es_admin() then raise exception 'Solo el administrador'; end if;
  if p_meses < 1 or p_meses > 24 then raise exception 'Meses fuera de rango'; end if;
  update public.cuentas
     set activo_hasta = greatest(activo_hasta, now()) + make_interval(months => p_meses),
         suspendida = false
   where id = p_user
  returning activo_hasta into nueva;
  insert into public.pagos_suscripcion (user_id, monto, meses, nota)
  values (p_user, coalesce(p_monto, 0), p_meses, p_nota);
  return nueva;
end $$;

-- Borra el último pago registrado por error y descuenta esos meses.
create or replace function public.deshacer_pago(p_pago bigint) returns void
language plpgsql security definer set search_path = public as $$
declare r record;
begin
  if not public.es_admin() then raise exception 'Solo el administrador'; end if;
  select * into r from public.pagos_suscripcion where id = p_pago;
  if not found then return; end if;
  update public.cuentas set activo_hasta = activo_hasta - make_interval(months => r.meses)
   where id = r.user_id;
  delete from public.pagos_suscripcion where id = p_pago;
end $$;

-- ---------- Eliminar cuenta (lo exige Google Play) ----------
create or replace function public.borrar_mi_cuenta() returns void
language plpgsql security definer set search_path = public, auth as $$
begin
  if auth.uid() is null then raise exception 'Sin sesión'; end if;
  delete from auth.users where id = auth.uid();   -- borra cuenta, libreta y pagos en cascada
end $$;

revoke all on function public.extender(uuid,int,numeric,text) from public, anon;
revoke all on function public.deshacer_pago(bigint)           from public, anon;
revoke all on function public.borrar_mi_cuenta()              from public, anon;
grant execute on function public.extender(uuid,int,numeric,text) to authenticated;
grant execute on function public.deshacer_pago(bigint)           to authenticated;
grant execute on function public.borrar_mi_cuenta()              to authenticated;

-- =====================================================================
--  DESPUÉS de crear TU cuenta en la app, conviértete en administrador
--  (cambia el correo por el tuyo y ejecuta solo esta línea):
--
--  update public.cuentas set es_admin = true, activo_hasta = now() + interval '100 years'
--  where email = 'tu-correo@ejemplo.com';
-- =====================================================================
