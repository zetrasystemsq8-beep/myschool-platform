# Controlling app updates and lock from Supabase

You change one row in the table `myschool.app_config` (Supabase > Table Editor, or the SQL Editor). Phones read it each time the app opens or comes back to the front.

| Column | What it does |
|---|---|
| `latest_version` | Newest version. Phones with an older one see a gentle "update available" note they can dismiss. |
| `min_version` | Oldest version allowed. Older phones must update. |
| `grace_until` | Until this date, phones below `min_version` only get a warning. After it, they are blocked. |
| `store_url` | The Google Play link the "Update" button opens. |
| `locked` + `lock_message` | Emergency lock: nobody can use the app until you switch it off. |
| `update_message` | Optional text shown instead of the standard update message. |

The version of a build is the number in `app/pubspec.yaml` (for example `0.2.0+1` is version `0.2.0`). Change it before you release.

## Examples (SQL Editor)
Announce a new version softly:
```sql
update myschool.app_config set latest_version = '0.2.0',
  store_url = 'https://play.google.com/store/apps/details?id=com.myschool.myschool_app' where id = 1;
```
Make it compulsory after a 7-day grace period:
```sql
update myschool.app_config set min_version = '0.2.0', grace_until = now() + interval '7 days' where id = 1;
```
Lock everything (and unlock):
```sql
update myschool.app_config set locked = true, lock_message = 'Back at 6pm. Sorry!' where id = 1;
update myschool.app_config set locked = false where id = 1;
```
Switch it all off: `update myschool.app_config set min_version='0.0.0', latest_version='0.0.0', grace_until=null, locked=false where id = 1;`

If a phone cannot reach Supabase, the app simply keeps working (it does not lock out people who are offline).
