-- AhaDay Supabase Database Schema
-- Run this in your Supabase SQL editor: https://supabase.com/dashboard/project/_/sql

-- 1. Lessons Table
create table if not exists public.lessons (
  id text primary key,
  title text not null,
  category text not null check (category in ('health', 'communication')),
  tags text[] not null default '{}',
  estimated_minutes integer not null default 2,
  hook text not null,
  sections jsonb not null default '[]'::jsonb,
  example text,
  common_mistake text,
  reflection text not null,
  takeaway text not null,
  source text not null,
  review_date date,
  published_at timestamptz not null default now()
);

-- 2. User Progress Table
create table if not exists public.user_progress (
  id uuid primary key default gen_random_uuid(),
  user_id text not null,
  lesson_id text not null references public.lessons(id) on delete cascade,
  completed_at timestamptz not null default now(),
  constraint user_lesson_unique unique (user_id, lesson_id)
);

-- 3. User Streaks Table
create table if not exists public.user_streaks (
  user_id text primary key,
  current_streak integer not null default 0,
  longest_streak integer not null default 0,
  last_completed_date date,
  updated_at timestamptz not null default now()
);

-- Indexes
create index if not exists idx_lessons_category on public.lessons(category);
create index if not exists idx_lessons_published_at on public.lessons(published_at desc);
create index if not exists idx_user_progress_user_id on public.user_progress(user_id);
create index if not exists idx_user_progress_completed_at on public.user_progress(completed_at desc);

-- Row Level Security (RLS)
alter table public.lessons enable row level security;
alter table public.user_progress enable row level security;
alter table public.user_streaks enable row level security;

-- Policies for public.lessons: Read-only for all clients
create policy "Allow public read access to lessons"
  on public.lessons for select
  using (true);

-- Policies for public.user_progress
create policy "Allow users to read their own progress"
  on public.user_progress for select
  using (auth.uid()::text = user_id or user_id = current_setting('request.jwt.claims', true)::json->>'sub');

create policy "Allow users to record their progress"
  on public.user_progress for insert
  with check (auth.uid()::text = user_id or user_id = current_setting('request.jwt.claims', true)::json->>'sub' or auth.role() = 'anon');

-- Policies for public.user_streaks
create policy "Allow users to read their own streak"
  on public.user_streaks for select
  using (auth.uid()::text = user_id or user_id = current_setting('request.jwt.claims', true)::json->>'sub');

create policy "Allow users to manage their streak"
  on public.user_streaks for all
  using (auth.uid()::text = user_id or user_id = current_setting('request.jwt.claims', true)::json->>'sub' or auth.role() = 'anon');

-- Seed initial lessons
insert into public.lessons (
  id,
  title,
  category,
  tags,
  estimated_minutes,
  hook,
  sections,
  example,
  common_mistake,
  reflection,
  takeaway,
  source,
  review_date,
  published_at
) values 
(
  'lesson-001',
  'Your body is probably missing something right now',
  'health',
  array['nutrition', 'energy', 'minerals', 'blood-test'],
  2,
  'You eat every day. You sleep. You drink water. So why do you still feel tired, lose hair, get cramps, or feel low for no reason? Most of the time, the answer is not a disease. It is a missing mineral.',
  '[
    {"heading": "What are minerals and why do they matter", "body": "Your body cannot make minerals on its own. It can only get them from food. Minerals are tiny nutrients inside food that your body uses to run almost everything. Your muscles, your brain, your hair, your heart, your immune system — all of them need specific minerals to work properly."},
    {"heading": "The three most commonly low minerals in India", "body": "Zinc — needed for hair growth, healing wounds, and fighting infections. Low zinc shows up as hair fall and slow healing.\n\nMagnesium — needed for sleep, muscle relaxation, and reducing anxiety. Low magnesium shows up as poor sleep, muscle cramps, and feeling stressed for no clear reason.\n\nIron — needed to carry oxygen in your blood. Low iron shows up as constant tiredness and difficulty concentrating."},
    {"heading": "A real example", "body": "Priya, 24, was losing a lot of hair. She tried every shampoo. Nothing worked. A basic blood test showed she was low on iron and zinc. Within three months of fixing her diet, her hair fall reduced significantly. She had been treating the symptom for a year. The cause was in her blood work all along."},
    {"heading": "The common mistake", "body": "Most people ignore these symptoms for too long, or they take random supplements without knowing what they are actually low on. Taking minerals you do not need can sometimes cause harm. Get a basic blood test first. It costs around 500 to 800 rupees at most diagnostic labs in India."}
  ]'::jsonb,
  'Priya, 24, was losing a lot of hair. She tried every shampoo. Nothing worked. A basic blood test showed she was low on iron and zinc. Within three months of fixing her diet, her hair fall reduced significantly.',
  'Most people ignore these symptoms for too long, or they take random supplements without knowing what they are actually low on. Taking minerals you do not need can sometimes cause harm. Get a basic blood test first.',
  'When did you last have a blood test? If it has been over a year and you feel consistently tired or have hair fall, your body might be telling you something.',
  'Minerals are not optional extras. They are the reason your body works. A basic blood test once a year is one of the most useful things you can do for yourself.',
  'National Institute of Nutrition, India. ICMR Dietary Guidelines 2024.',
  '2026-01-01',
  now()
),
(
  'lesson-002',
  'Why you freeze when someone asks you a question',
  'communication',
  array['confidence', 'conversations', 'speaking', 'presence'],
  2,
  'Someone asks you an unexpected question in a meeting or casual chat, and your mind goes blank. Why does this happen, and how do you buy time without sounding nervous?',
  '[
    {"heading": "The biology of freezing", "body": "When put on the spot, your brain perceives sudden social evaluation as a mini threat. Blood flow shifts slightly away from the prefrontal cortex (rational thought) to amygdala activation. You do not lack knowledge; you lack the 2 seconds needed to reconnect."},
    {"heading": "The golden pause", "body": "People often feel silence is awkward. In reality, a deliberate 2-second pause before speaking makes you appear confident, deliberate, and thoughtful, whereas stammering immediately signals anxiety."},
    {"heading": "The buffer phrase", "body": "Use a simple buffer phrase: \"That is a great point, let me think about how to frame this,\" or \"Let me break that down into two parts.\" This instantly relieves pressure and cues your brain into answer mode."},
    {"heading": "The common mistake", "body": "Trying to answer before you have chosen your conclusion. If you know the one sentence you want to end with, the rest of your response will naturally flow toward it."}
  ]'::jsonb,
  'Rahul in sprint reviews would always rush to answer and stumble over words. He started taking a slow sip of water and counting 2 seconds before speaking. Colleagues immediately perceived him as more authoritative.',
  'Filling the void with rapid filler words (um, ah, like) before your thoughts have formed.',
  'The next time someone asks you a question today, intentionally pause for two slow seconds before uttering your first word.',
  'Silence is not incompetence; it is composure. Take two seconds before answering.',
  'Harvard Business Review: The Power of the Intentional Pause in Executive Presence.',
  '2026-01-01',
  now()
)
on conflict (id) do nothing;
