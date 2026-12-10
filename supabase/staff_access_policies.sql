-- EGRA staff access policies
-- Run in Supabase SQL Editor after the main school schema.
-- First create staff accounts in Authentication > Users (invite only).
-- Do NOT enable public sign-ups. This grants authenticated staff access to
-- school records; use trusted staff accounts only.

do $$
declare
  table_name text;
begin
  foreach table_name in array array[
    'school_settings',
    'classes',
    'students',
    'teachers',
    'attendance',
    'school_fees',
    'fee_payments',
    'subjects',
    'examinations',
    'exam_results'
  ]
  loop
    if to_regclass(format('public.%I', table_name)) is not null then
      execute format('alter table public.%I enable row level security', table_name);
      execute format('drop policy if exists "authenticated staff access" on public.%I', table_name);
      execute format(
        'create policy "authenticated staff access" on public.%I for all to authenticated using (auth.uid() is not null) with check (auth.uid() is not null)',
        table_name
      );
    end if;
  end loop;
end $$;
