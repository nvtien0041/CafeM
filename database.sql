-- Chạy một lần trong Supabase SQL Editor trên project mới.
begin;
create table public.cafe_members (user_id uuid primary key references auth.users(id), display_name text not null check (length(display_name) between 1 and 50));
create table public.cafe_counter (id integer primary key check(id=1), total bigint not null default 0);
insert into public.cafe_counter values (1,0);
create table public.cafe_checks (seq bigint primary key, request_id uuid unique not null, user_id uuid not null references public.cafe_members(user_id), checked_at timestamptz not null default clock_timestamp());
create table public.cafe_payments (batch bigint primary key check(batch>0), user_id uuid not null references public.cafe_members(user_id), paid_at timestamptz not null default clock_timestamp());
alter table public.cafe_members enable row level security;
alter table public.cafe_counter enable row level security;
alter table public.cafe_checks enable row level security;
alter table public.cafe_payments enable row level security;
revoke all on public.cafe_members,public.cafe_counter,public.cafe_checks,public.cafe_payments from public,anon,authenticated;
create function public.cafe_snapshot() returns jsonb language plpgsql security definer set search_path='' as $$
declare result jsonb;
begin
 if not exists(select 1 from public.cafe_members where user_id=auth.uid()) then raise exception 'Tài khoản chưa được cấp quyền'; end if;
 select jsonb_build_object('total',c.total,'checks',coalesce((select jsonb_agg(jsonb_build_object('seq',x.seq,'name',m.display_name,'at',x.checked_at) order by x.seq desc) from public.cafe_checks x join public.cafe_members m on m.user_id=x.user_id),'[]'::jsonb),'payments',coalesce((select jsonb_agg(jsonb_build_object('batch',p.batch,'name',m.display_name,'at',p.paid_at)) from public.cafe_payments p join public.cafe_members m on m.user_id=p.user_id),'[]'::jsonb),'me',(select display_name from public.cafe_members where user_id=auth.uid())) into result from public.cafe_counter c where c.id=1;
 return result;
end; $$;
create function public.cafe_check(p_request uuid) returns void language plpgsql security definer set search_path='' as $$
declare n bigint; u uuid := auth.uid();
begin
 if not exists(select 1 from public.cafe_members where user_id=u) then raise exception 'Tài khoản chưa được cấp quyền'; end if;
 if p_request is null then raise exception 'Thiếu mã thao tác'; end if;
 select total into n from public.cafe_counter where id=1 for update;
 if exists(select 1 from public.cafe_checks where request_id=p_request) then return; end if;
 if exists(select 1 from public.cafe_checks where user_id=u and checked_at > clock_timestamp()-interval '1 second') then raise exception 'Bạn vừa check, vui lòng thử lại sau 1 giây'; end if;
 insert into public.cafe_checks(seq,request_id,user_id) values(n+1,p_request,u);
 update public.cafe_counter set total=n+1 where id=1;
end; $$;
create function public.cafe_pay(p_batch bigint) returns void language plpgsql security definer set search_path='' as $$
declare n bigint; u uuid := auth.uid();
begin
 if not exists(select 1 from public.cafe_members where user_id=u) then raise exception 'Tài khoản chưa được cấp quyền'; end if;
 select total into n from public.cafe_counter where id=1 for update;
 if p_batch is null or p_batch<1 or p_batch>n/10 then raise exception 'Đợt chưa đủ 10 ly'; end if;
 insert into public.cafe_payments(batch,user_id) values(p_batch,u) on conflict(batch) do nothing;
end; $$;
revoke all on function public.cafe_snapshot(),public.cafe_check(uuid),public.cafe_pay(bigint) from public,anon,authenticated;
grant execute on function public.cafe_snapshot(),public.cafe_check(uuid),public.cafe_pay(bigint) to authenticated;
commit;
