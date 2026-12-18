FTC SCOUTING HUB — MOBILE + GOOGLE LOGIN + ADMIN EDITION

FILES
- FTC_Scouting_Hub_Mobile_Admin.html : keeps the original dark FTC Scouting Hub UI, with mobile layout and secure sign-in/admin controls.
- supabase_setup_admin.sql : migration for Google-authenticated users, admin allow-list, RLS, realtime, and secure team deletion.

IMPORTANT BEFORE YOU RUN
1. This version requires Supabase Google sign-in. The HTML uses your existing Supabase project URL:
   https://hmvxrinyzxuxmczookrx.supabase.co
2. It expects the existing tables app_state, scouting_reports, and team_comments. The SQL adds owner_id columns and changes access rules; existing rows are preserved, but old reports/comments with no owner_id remain viewable and are not automatically assigned to a Google account.
3. Back up your Supabase data before applying the migration.
4. This setup removes anonymous access. All scouts must sign in with Google to read/write shared data.

INSTALL / MIGRATE SUPABASE
1. Open Supabase Dashboard for project hmvxrinyzxuxmczookrx.
2. Open SQL Editor -> New query.
3. Open supabase_setup_admin.sql, copy all of it, paste into SQL Editor, and Run.
4. The script is safe to re-run for this schema and checks Realtime publication membership before adding tables.
5. Add the Google account email that should be the first Admin. Replace the example with the exact Google email, then run this SQL as a separate query:

   insert into public.ftc_admins(email)
   values (lower('YOUR_GOOGLE_EMAIL@gmail.com'))
   on conflict (email) do nothing;

   Example only: use the Gmail/Google Workspace email that you will actually use to sign in. Do not leave YOUR_GOOGLE_EMAIL@gmail.com unchanged.

ADMIN ROLE MODEL
- There is no shared admin password/PIN embedded in the HTML. A password or PIN checked only in browser code is not secure because anyone can inspect the file and bypass it.
- Admin access is granted to the Google email stored in public.ftc_admins. The same Google account must be used in the app.
- Admins can add/delete teams, edit shared scouting fields, reset the shared form, and change the season name.
- All signed-in scouts can fill and save their own scouting report and post comments.
- Database RLS enforces the permissions. Hiding admin buttons in the UI is only a convenience, not the security boundary.
- To add another admin, run the same INSERT query with that person's Google email. To remove an admin:

   delete from public.ftc_admins where lower(email) = lower('EMAIL_TO_REMOVE@gmail.com');

GOOGLE LOGIN CONFIGURATION
1. In Supabase Dashboard -> Authentication -> Sign In / Providers -> Google, enable Google.
2. Open Google Cloud Console / Google Auth Platform and create an OAuth Client ID of type Web application.
3. In Authorized JavaScript origins, add the origin of the hosted app, for example https://your-site.example (origin only; no file path).
4. In Authorized redirect URIs, add the Supabase callback URL shown in the Supabase Google provider screen. It normally looks like:
   https://hmvxrinyzxuxmczookrx.supabase.co/auth/v1/callback
5. Copy the Google Client ID and Client Secret into the Google provider settings in Supabase and save. Never put the Google Client Secret in the HTML.
6. In Supabase Authentication -> URL Configuration, set Site URL to the hosted app URL and add that app URL to Redirect URLs (for example https://your-site.example/**).
7. Host the HTML using HTTPS (GitHub Pages, Netlify, or another static host). Google OAuth will not work by double-clicking the HTML file with file://.
8. Open the hosted site, set Project URL and Supabase Publishable Key in Setup on each device/browser, then click Sign in with Google.

MOBILE USE
- Open the hosted web address in Chrome/Safari on the phone.
- Use Add to Home Screen / Install app from the browser menu for an app-like shortcut.
- Team selector becomes a horizontal, touch-friendly scroller; forms and pop-ups adapt to phone width.

DATA / SECURITY NOTES
- Keep the Supabase Publishable Key in the HTML/browser only; never use sb_secret_... or service_role.
- The SQL migration revokes anon access and grants data access only to authenticated users under RLS policies.
- The admin list is checked by a SECURITY DEFINER function using the signed-in Supabase JWT email.
- Team deletion uses an admin-only database function so the team, its scouting reports, and comments are deleted atomically.
- Existing reports/comments with owner_id NULL remain visible after migration. They won't be editable by a normal scout unless migrated/assigned by an administrator.
- Theme choice is local to each device/browser; shared team settings and scouting data sync through Supabase.

If Google login redirects back but shows an error, check the exact hosted URL in Supabase Redirect URLs and check the JavaScript origin and Supabase callback URI in Google Cloud.
