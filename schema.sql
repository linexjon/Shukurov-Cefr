-- CEFR PRO schema (Supabase / Postgres). Run in the Supabase SQL editor.
create type cefr_level as enum ('A1','A2','B1','B2','C1','C2');
create type skill as enum ('reading','listening','writing','speaking');
create type qtype as enum ('mcq','tfng','match_headings','match_info','gap_fill',
  'multi_match','note_completion','sentence_completion','match_speakers');

create table profiles (
  id uuid primary key references auth.users on delete cascade,
  display_name text,
  target_level cefr_level default 'B2',
  ui_language text default 'en' check (ui_language in ('en','uz')),
  daily_goal_minutes int default 30,
  created_at timestamptz default now()
);

create table passages (            -- reading texts and listening items
  id uuid primary key default gen_random_uuid(),
  skill skill not null check (skill in ('reading','listening')),
  level cefr_level not null,
  title text not null,
  body text,                       -- reading text or listening transcript
  audio_path text,                 -- Storage path; null = not playable
  duration_sec int default 900,
  created_at timestamptz default now()
);

create table questions (
  id uuid primary key default gen_random_uuid(),
  passage_id uuid references passages on delete cascade,
  type qtype not null,
  prompt text not null,
  options jsonb,                   -- choices / headings / speakers
  answer jsonb not null,           -- never sent to client before submit
  explanation text,
  position int not null
);

create table writing_tasks (
  id uuid primary key default gen_random_uuid(),
  level cefr_level not null,
  kind text check (kind in ('email','letter','essay','report','article')),
  prompt text not null,
  min_words int, max_words int, time_limit_min int default 30
);

create table speaking_prompts (
  id uuid primary key default gen_random_uuid(),
  part int check (part in (1,2,3)),
  level cefr_level not null,
  topic text, prompt text not null,
  prep_sec int default 60, speak_sec int default 120
);

create table attempts (            -- one row per practice or exam section
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references profiles on delete cascade,
  skill skill not null,
  source_id uuid,                  -- passage / task / prompt
  mock_exam_id uuid,
  answers jsonb, score numeric, max_score numeric,
  est_level cefr_level,            -- ESTIMATE, not official
  feedback jsonb,                  -- AI evaluation result
  transcript text,
  time_spent_sec int,
  created_at timestamptz default now()
);

create table mock_exams (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references profiles on delete cascade,
  status text default 'in_progress' check (status in ('in_progress','completed')),
  est_overall cefr_level, report jsonb,
  started_at timestamptz default now(), finished_at timestamptz
);
alter table attempts add foreign key (mock_exam_id) references mock_exams;

create table vocab_items (
  id uuid primary key default gen_random_uuid(),
  level cefr_level not null, word text not null, pos text,
  definition text, example text,
  synonyms text[], antonyms text[], collocations text[],
  is_phrasal boolean default false
);

create table user_vocab (          -- notebook + SM-2 spaced repetition
  user_id uuid references profiles on delete cascade,
  vocab_id uuid references vocab_items,
  custom_word text, custom_note text,
  ease numeric default 2.5, interval_days int default 0,
  repetitions int default 0, due_at timestamptz default now(),
  primary key (user_id, vocab_id)
);

create table study_days (          -- streaks and goals
  user_id uuid references profiles on delete cascade,
  day date, minutes int default 0,
  primary key (user_id, day)
);

create table tutor_messages (
  id bigint generated always as identity primary key,
  user_id uuid references profiles on delete cascade,
  role text check (role in ('user','assistant')),
  content text not null, created_at timestamptz default now()
);

create index on attempts (user_id, skill, created_at desc);
create index on user_vocab (user_id, due_at);

-- Row Level Security
alter table profiles enable row level security;
alter table attempts enable row level security;
alter table mock_exams enable row level security;
alter table user_vocab enable row level security;
alter table study_days enable row level security;
alter table tutor_messages enable row level security;
create policy own_profile on profiles for all using (id = auth.uid());
create policy own_attempts on attempts for all using (user_id = auth.uid());
create policy own_mocks on mock_exams for all using (user_id = auth.uid());
create policy own_vocab on user_vocab for all using (user_id = auth.uid());
create policy own_days on study_days for all using (user_id = auth.uid());
create policy own_chat on tutor_messages for all using (user_id = auth.uid());

-- Content tables: readable by signed-in users, writes via service role only.
-- `questions.answer` must be read server-side only (route handlers using the
-- service role), so answers are never exposed before submission.
alter table passages enable row level security;
alter table questions enable row level security;
create policy read_passages on passages for select using (auth.role() = 'authenticated');
-- no select policy on questions: access only through server API routes

create function handle_new_user() returns trigger as $$
begin
  insert into profiles (id, display_name) values (new.id, new.raw_user_meta_data->>'name');
  return new;
end; $$ language plpgsql security definer;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function handle_new_user();
