-- The "Reminder emails" switch in You (ADR-0013): a signed-in person reads and sets their own win-back opt-out.
create or replace function public.heir_email_reminders_get() returns boolean
language sql stable security definer set search_path = public as $$
  select auth.uid() is not null and not exists (select 1 from public.heir_email_optout where user_id = auth.uid());
$$;

create or replace function public.heir_email_reminders_set(p_on boolean) returns boolean
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'Sign in first.'; end if;
  if p_on then
    delete from public.heir_email_optout where user_id = auth.uid();
  else
    insert into public.heir_email_optout (user_id, via) values (auth.uid(), 'app') on conflict (user_id) do nothing;
  end if;
  return p_on;
end $$;

revoke all on function public.heir_email_reminders_get(), public.heir_email_reminders_set(boolean) from public, anon;
grant execute on function public.heir_email_reminders_get(), public.heir_email_reminders_set(boolean) to authenticated;
