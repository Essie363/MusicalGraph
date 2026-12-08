-- Run in the MusicalGraph Supabase SQL Editor after a shows import that
-- supplies explicit IDs. Such imports do not advance the serial sequence.
begin;
set local lock_timeout = '10s';
lock table public.shows in share row exclusive mode;

do $$
declare
  show_id_sequence regclass := pg_get_serial_sequence('public.shows', 'id')::regclass;
  highest_show_id bigint;
  sequence_next_id bigint;
  repaired_next_id bigint;
begin
  if show_id_sequence is null then
    raise exception 'No owned sequence found for public.shows.id';
  end if;

  select max(id) into highest_show_id from public.shows;
  execute format(
    'select last_value + case when is_called then 1 else 0 end from %s',
    show_id_sequence
  ) into sequence_next_id;

  repaired_next_id := greatest(highest_show_id + 1, sequence_next_id);
  if repaired_next_id > sequence_next_id then
    execute format('alter sequence %s restart with %s', show_id_sequence, repaired_next_id);
  end if;

  raise notice 'Next show ID: %', repaired_next_id;
end;
$$;

commit;
