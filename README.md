# SUSE / SULEYMAN: setup and deployment

Files: `index.html`, `vercel.json`, `supabase/setup.sql` (tables, security rules, storage buckets), `supabase/add-owner.sql`.

## A. Supabase
1. Open your project at supabase.com (use the project that your publishable key belongs to).
2. **SQL Editor > New query**: paste all of `supabase/setup.sql`, then Run.
3. **Authentication > Sign In / Providers**: turn **off** "Allow new users to sign up". Keep the Email provider on. Leave anonymous sign-ins off.
4. **Authentication > Users > Add user > Create new user**: your email, a long unique password, tick **Auto Confirm User**.
5. SQL Editor: open `supabase/add-owner.sql`, replace the email, Run. It must return your email.
6. **Project Settings > Data API** (or the **Connect** button): copy the Project URL (`https://xxxx.supabase.co`).
7. In `index.html`, search `PASTE_YOUR_SUPABASE_PROJECT_URL` and replace it with that URL. Keep the quotes.
   Never put a `service_role` or `sb_secret_...` key in this file.

## B. GitHub and Vercel
1. Put these files in the root of your repository (replace the old `index.html`). On GitHub in a browser: **Add file > Upload files > Commit**.
2. If your repository has an `_assets` folder with your portrait, keep it. If not, the site shows "SI" initials until you upload a portrait in the dashboard.
3. First deployment: vercel.com > **Add New > Project** > import the repository > Framework Preset **Other**, no build command, no output directory > **Deploy**. An existing project redeploys on commit.

## C. Login, magic link and password recovery URLs
In Supabase **Authentication > URL Configuration**:
- **Site URL**: `https://YOUR-SITE.vercel.app/`
- **Redirect URLs**: add `https://YOUR-SITE.vercel.app/` and any custom domain, each exactly with the trailing slash.

Supabase's built-in email sender is only for testing: it is strictly rate limited and may deliver only to your project team's addresses. For reliable magic links and resets, set up custom SMTP under Authentication > Emails.
To hide the magic link button, set `MAGIC_LINK_ENABLED=false` in `index.html`.

## D. First sign-in
1. Open your site, scroll to the bottom, tap **Owner login**.
2. On Overview tap **Publish this content to Supabase**. Do this first on the phone/computer **and the same web address** where you used the old editor, because old edits live only in that browser. Elsewhere, the original default content is copied.
3. Upload your portrait under **Profile & media**.
4. Optional: **Settings > Enable MFA**.

New services, posts and gallery uploads start as drafts. Tick **Published** and save to show them.

## E. Check the live site (10 minutes)
- [ ] Edit your location, then confirm it changed on a second device.
- [ ] Upload and delete a gallery image.
- [ ] Send a contact message while signed out; read it in Messages.
- [ ] Refresh while signed in (stays signed in); sign out.
- [ ] "Forgot password": open the email link and set a new password.
- [ ] Magic link.
- [ ] If using MFA: sign out, sign in, enter the code.

## Things to know
- Files in public buckets open for anyone who has the exact link, including images of unpublished gallery items. Put confidential files in **Private files**.
- The contact form allows 3 messages per phone number per hour and 30 in total per 10 minutes. This is basic protection, not a CAPTCHA; a spammer could use up the total and block real visitors for a while.
- Only content is translated in the Translations panel (hero and About), plus services and posts per language, as before. Button and heading translations stay in the code.
- Lost your authenticator? In SQL Editor: `delete from auth.mfa_factors where user_id = (select id from auth.users where email = 'YOUR-EMAIL');`
- The old Canva Sheet no longer receives messages. Export any existing ones from Canva.

## What was tested
**Verified in a local PostgreSQL 16** with stand-ins for Supabase's auth and storage tables (46/46): `setup.sql` runs twice without error; visitors and non-owners cannot write, read messages, or manage files; the owner can; MFA-enrolled owner needs the second step; message limits work.

**Verified in a phone-sized Chromium with a simulated Supabase** (33/33): login rejection and success, first-time import, old-edit migration with a stored image, save/publish/delete, uploads, messages, reset, session restore, logout, no script errors.

**Not tested:** anything against your real Supabase project; loading the real supabase-js library from the CDN; actual Storage size/type enforcement; real emails (magic link, recovery); real MFA enrolment; the Vercel deployment; desktop layout; Safari and Firefox.
