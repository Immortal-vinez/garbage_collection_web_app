alter table public.app_documents
  drop constraint if exists app_documents_collection_check;

alter table public.app_documents
  add constraint app_documents_collection_check check (
    collection in (
      'categories',
      'users',
      'service_areas',
      'subscription_plans',
      'subscriptions',
      'subscription_requests',
      'subscription_schedules',
      'pickups',
      'waste_issues',
      'collector_shifts'
    )
  );

create index if not exists app_documents_collector_idx
  on public.app_documents (collection, (payload ->> 'collectorId'));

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
      if (new.payload - 'status' - 'updatedAt' - 'startedAt'
            - 'completedAt' - 'missedAt')
          is distinct from
          (old.payload - 'status' - 'updatedAt' - 'startedAt'
            - 'completedAt' - 'missedAt')
         or new.payload ->> 'collectorId' is distinct from auth.uid()::text
        or new.payload ->> 'status' is null
         or not (
           (old.payload ->> 'status' = 'scheduled'
             and new.payload ->> 'status' in ('in_progress', 'completed', 'missed'))
           or (old.payload ->> 'status' = 'in_progress'
             and new.payload ->> 'status' in ('completed', 'missed'))
         ) then
        raise exception 'Collectors can only advance the status of assigned pickups.';
      end if;
    end if;

    if old.collection = 'collector_shifts'
       and old.id = auth.uid()::text
       and new.id is distinct from old.id then
      raise exception 'Collectors can only update their own shift.';
    end if;

    if new.collection = 'collector_shifts'
       and new.id <> auth.uid()::text then
      raise exception 'Collectors can only update their own shift.';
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
    when 'collector_shifts' then id = auth.uid()::text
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
      and payload ->> 'collectorId' is null
      or public.is_app_admin()
    when 'collector_shifts' then id = auth.uid()::text
      and payload ->> 'collectorId' = auth.uid()::text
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
    when 'collector_shifts' then id = auth.uid()::text
      or public.is_app_admin()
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
    when 'collector_shifts' then id = auth.uid()::text
      and payload ->> 'collectorId' = auth.uid()::text
      or public.is_app_admin()
    when 'waste_issues' then public.is_app_admin()
      or payload ->> 'userId' = auth.uid()::text
        and payload ->> 'status' = 'reported'
    else public.is_app_admin()
  end
);

grant select, insert, update on public.app_documents to authenticated;
