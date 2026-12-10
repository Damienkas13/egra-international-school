-- EGRA INTERNATIONAL SCHOOL
-- Run this script in Supabase Dashboard > SQL Editor > New query.
-- Access is restricted to signed-in Supabase users. Disable public sign-ups
-- and invite only authorised school staff in Authentication > Users.

create extension if not exists pgcrypto;

create table if not exists public.students (
  id uuid primary key default gen_random_uuid(),
  admission_number text not null unique,
  full_name text not null,
  date_of_birth date,
  gender text,
  class_name text not null,
  department text check (department in ('Nursery','Primary','Secondary')),
  guardian_name text,
  guardian_phone text,
  address text,
  photo_url text,
  academic_year text not null default '2026-2027',
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.teachers (
  id uuid primary key default gen_random_uuid(),
  full_name text not null,
  email text,
  phone text,
  subject_speciality text,
  department text,
  created_at timestamptz not null default now()
);

create table if not exists public.attendance (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.students(id) on delete cascade,
  attendance_date date not null default current_date,
  status text not null check (status in ('Present','Absent','Late','Excused')),
  notes text,
  recorded_by uuid references auth.users(id),
  created_at timestamptz not null default now(),
  unique(student_id, attendance_date)
);

create table if not exists public.fee_payments (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.students(id) on delete restrict,
  amount numeric(14,2) not null check (amount > 0),
  currency text not null check (currency in ('USD','CDF')),
  payment_date date not null default current_date,
  term text,
  academic_year text not null default '2026-2027',
  payment_method text,
  reference text,
  notes text,
  recorded_by uuid references auth.users(id),
  created_at timestamptz not null default now()
);

create table if not exists public.exams (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  class_name text not null,
  subject text not null,
  term text not null,
  academic_year text not null default '2026-2027',
  max_marks numeric(6,2) not null default 100 check (max_marks > 0),
  pass_percentage numeric(5,2) not null default 50 check (pass_percentage between 0 and 100),
  exam_date date,
  created_at timestamptz not null default now()
);

create table if not exists public.exam_marks (
  id uuid primary key default gen_random_uuid(),
  exam_id uuid not null references public.exams(id) on delete cascade,
  student_id uuid not null references public.students(id) on delete cascade,
  marks_obtained numeric(7,2) not null check (marks_obtained >= 0),
  teacher_comment text,
  created_at timestamptz not null default now(),
  unique(exam_id, student_id)
);

create index if not exists students_class_idx on public.students(class_name);
create index if not exists attendance_date_idx on public.attendance(attendance_date);
create index if not exists fee_payments_student_idx on public.fee_payments(student_id);
create index if not exists exams_class_idx on public.exams(class_name);
create index if not exists exam_marks_student_idx on public.exam_marks(student_id);

alter table public.students enable row level security;
alter table public.teachers enable row level security;
alter table public.attendance enable row level security;
alter table public.fee_payments enable row level security;
alter table public.exams enable row level security;
alter table public.exam_marks enable row level security;

-- Every operation requires an authenticated Supabase account.
-- Only invite trusted school staff; do not enable unrestricted public sign-up.
do $$
declare t text;
begin
  foreach t in array array['students','teachers','attendance','fee_payments','exams','exam_marks']
  loop
    execute format('drop policy if exists "staff manage %I" on public.%I', t, t);
    execute format(
      'create policy "staff manage %I" on public.%I for all to authenticated using (auth.uid() is not null) with check (auth.uid() is not null)',
      t, t
    );
  end loop;
end $$;
