-- Run AFTER creating your user in Authentication > Users. Replace the email.
insert into public.admin_users (user_id)
select id from auth.users where lower(email) = lower('YOUR-OWNER-EMAIL@example.com')
on conflict do nothing;

-- Must return exactly one row (your email):
select u.email from public.admin_users a join auth.users u on u.id = a.user_id;
