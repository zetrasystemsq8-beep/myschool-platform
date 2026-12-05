# Finding and removing MySchool accounts (shared Supabase project)

Every account MySchool creates carries an invisible mark: `auth.users.raw_app_meta_data = {"myschool": true}`.
Student sign-in addresses also end in `@students.myschool.local`. Your other apps' accounts do not have the mark.

## See them (safe, changes nothing)
```sql
select id, email, created_at from auth.users where raw_app_meta_data @> '{"myschool": true}' order by created_at;
select count(*) from auth.users where raw_app_meta_data @> '{"myschool": true}';
```

## Take MySchool out completely (IRREVERSIBLE: deletes ALL schools, students, results, fees and messages)
Run these in order, only if you really mean it, and take a backup first.
```sql
delete from storage.objects where bucket_id like 'myschool-%';
delete from storage.buckets where id like 'myschool-%';
drop schema myschool cascade;
drop schema ms_private cascade;
delete from auth.users where raw_app_meta_data @> '{"myschool": true}';
```
The schemas go first because the students' records point at their accounts; the accounts can only be deleted afterwards.

## Careful
Someone who uses the same email in MySchool and in another app has ONE account in a shared project. Deleting it removes them from the other app too.
The cleanest answer is a separate Supabase project just for MySchool (see launch-checklist.md, step 1).
