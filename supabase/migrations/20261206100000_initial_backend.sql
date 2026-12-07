create table if not exists public.app_documents (
  collection text not null,
  id text not null,
  payload jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (collection, id),
  constraint app_documents_collection_check check (
    collection in (
      'categories',
      'users',
      'service_areas',
      'subscription_plans',
      'subscriptions',
      'subscription_requests',
      'subscription_schedules',
      'pickups',
      'waste_issues'
    )
  )
);

create index if not exists app_documents_user_idx
  on public.app_documents (collection, (payload ->> 'userId'));
create index if not exists app_documents_status_idx
  on public.app_documents (collection, (payload ->> 'status'));

insert into public.app_documents (collection, id, payload)
values
  ('categories', 'plastic', '{"name":"Plastic"}'::jsonb),
  ('categories', 'paper', '{"name":"Paper"}'::jsonb),
  ('categories', 'glass', '{"name":"Glass"}'::jsonb),
  ('categories', 'metal', '{"name":"Metal"}'::jsonb),
  ('categories', 'organic', '{"name":"Organic"}'::jsonb),
  ('categories', 'e-waste', '{"name":"E-waste"}'::jsonb)
on conflict (collection, id) do nothing;

alter table public.app_documents enable row level security;

create or replace function public.is_app_admin()
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1
    from public.app_documents
    where collection = 'users'
      and id = auth.uid()::text
      and payload ->> 'role' = 'admin'
  );
$$;

revoke all on function public.is_app_admin() from public;
grant execute on function public.is_app_admin() to authenticated;

create or replace function public.protect_app_document()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  new.updated_at := now();

  if auth.uid() is not null and not public.is_app_admin() then
    if old.collection = 'users'
       and old.id = auth.uid()::text
       and old.payload ->> 'role' is distinct from new.payload ->> 'role' then
      raise exception 'Only an administrator can change a user role.';
    end if;

    if old.collection = 'pickups'
       and old.payload ->> 'userId' = auth.uid()::text then
      if (new.payload - 'status' - 'updatedAt')
          is distinct from (old.payload - 'status' - 'updatedAt')
         or new.payload ->> 'status' <> 'cancelled' then
        raise exception 'Customers can only cancel their own scheduled pickups.';
      end if;
    end if;

    if old.collection = 'pickups'
       and old.payload ->> 'collectorId' = auth.uid()::text then
      if (new.payload - 'status' - 'updatedAt')
          is distinct from (old.payload - 'status' - 'updatedAt')
         or new.payload ->> 'status' not in ('scheduled', 'completed', 'cancelled') then
        raise exception 'Collectors can only update pickup status.';
      end if;
    end if;

    if old.collection = 'waste_issues'
       and old.payload ->> 'userId' = auth.uid()::text
       and (new.payload - 'title' - 'description' - 'type' - 'priority'
            - 'location' - 'photoUrls' - 'updatedAt')
           is distinct from
           (old.payload - 'title' - 'description' - 'type' - 'priority'
            - 'location' - 'photoUrls' - 'updatedAt') then
      raise exception 'Customers can only edit the details of their own issue.';
    end if;
  end if;

  return new;
end;
$$;

drop trigger if exists protect_app_document on public.app_documents;
create trigger protect_app_document
before update on public.app_documents
for each row execute function public.protect_app_document();

create or replace function public.create_app_profile()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  insert into public.app_documents (collection, id, payload)
  values (
    'users',
    new.id::text,
    jsonb_build_object(
      'email', new.email,
      'fname', coalesce(new.raw_user_meta_data ->> 'fname', ''),
      'lname', coalesce(new.raw_user_meta_data ->> 'lname', ''),
      'phone_number', coalesce(new.raw_user_meta_data ->> 'phone_number', ''),
      'address', coalesce(new.raw_user_meta_data ->> 'address', ''),
      'pickupArea', coalesce(new.raw_user_meta_data ->> 'pickupArea', ''),
      'role', 'customer',
      'createdAt', jsonb_build_object(
        '__ts', floor(extract(epoch from now()) * 1000)::bigint
      )
    )
  )
  on conflict (collection, id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created_app_profile on auth.users;
create trigger on_auth_user_created_app_profile
after insert on auth.users
for each row execute function public.create_app_profile();

drop policy if exists "app documents read by access scope" on public.app_documents;
create policy "app documents read by access scope"
on public.app_documents for select to authenticated
using (
  case collection
    when 'users' then id = auth.uid()::text or public.is_app_admin()
    when 'categories' then true
    when 'service_areas' then true
    when 'subscription_plans' then payload ->> 'isActive' = 'true'
      or public.is_app_admin()
    when 'subscriptions' then true
    when 'subscription_requests' then payload ->> 'userId' = auth.uid()::text
      or public.is_app_admin()
    when 'subscription_schedules' then payload ->> 'userId' = auth.uid()::text
      or public.is_app_admin()
    when 'pickups' then payload ->> 'userId' = auth.uid()::text
      or payload ->> 'collectorId' = auth.uid()::text
      or public.is_app_admin()
    when 'waste_issues' then payload ->> 'userId' = auth.uid()::text
      or public.is_app_admin()
    else public.is_app_admin()
  end
);

drop policy if exists "app documents insert by owner or admin" on public.app_documents;
create policy "app documents insert by owner or admin"
on public.app_documents for insert to authenticated
with check (
  case collection
    when 'users' then id = auth.uid()::text and payload ->> 'role' = 'customer'
      or public.is_app_admin()
    when 'subscription_requests' then payload ->> 'userId' = auth.uid()::text
      and payload ->> 'status' = 'pending'
      or public.is_app_admin()
    when 'pickups' then payload ->> 'userId' = auth.uid()::text
      and payload ->> 'status' = 'scheduled'
      or public.is_app_admin()
    when 'waste_issues' then payload ->> 'userId' = auth.uid()::text
      and payload ->> 'status' = 'reported'
      or public.is_app_admin()
    else public.is_app_admin()
  end
);

drop policy if exists "app documents update by access scope" on public.app_documents;
create policy "app documents update by access scope"
on public.app_documents for update to authenticated
using (
  case collection
    when 'users' then id = auth.uid()::text or public.is_app_admin()
    when 'pickups' then public.is_app_admin()
      or payload ->> 'userId' = auth.uid()::text
        and payload ->> 'status' = 'scheduled'
      or payload ->> 'collectorId' = auth.uid()::text
    when 'waste_issues' then public.is_app_admin()
      or payload ->> 'userId' = auth.uid()::text
        and payload ->> 'status' = 'reported'
    else public.is_app_admin()
  end
)
with check (
  case collection
    when 'users' then id = auth.uid()::text or public.is_app_admin()
    when 'pickups' then public.is_app_admin()
      or payload ->> 'userId' = auth.uid()::text
        and payload ->> 'status' = 'cancelled'
      or payload ->> 'collectorId' = auth.uid()::text
    when 'waste_issues' then public.is_app_admin()
      or payload ->> 'userId' = auth.uid()::text
        and payload ->> 'status' = 'reported'
    else public.is_app_admin()
  end
);

drop policy if exists "app documents delete by owner or admin" on public.app_documents;
create policy "app documents delete by owner or admin"
on public.app_documents for delete to authenticated
using (
  public.is_app_admin()
  or collection = 'waste_issues'
    and payload ->> 'userId' = auth.uid()::text
    and payload ->> 'status' = 'reported'
);

grant select, insert, update, delete on public.app_documents to authenticated;

do $$
begin
  alter publication supabase_realtime add table public.app_documents;
exception
  when duplicate_object then null;
end;
$$;
