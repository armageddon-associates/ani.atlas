# ani.atlas account setup

The sign-in screen uses Supabase Auth for email/password accounts and a private Postgres row for each user's anime library. Passwords are handled by Supabase Auth; the app never stores them.

## Connect a Supabase project

1. Create a Supabase project and open its SQL Editor.
2. Run [`supabase/schema.sql`](supabase/schema.sql). The library and subscription tables use row-level security; the database enforces the Free plan's five-series limit. Subscription entitlements can only be written by a trusted server-side payment integration.
3. In Supabase Authentication settings, enable email/password sign-in and email confirmation. Set the minimum password length to 12 and require uppercase, lowercase, digits, and symbols.
4. Add the production domain and local development URL to the Auth redirect URL allow list. Configure a custom SMTP provider before production use so confirmation and password reset mail delivery is reliable.
5. Copy the Project URL and publishable key into [`src/outputs/auth-config.js`](src/outputs/auth-config.js). That file is public by design; never use a secret or `service_role` key in the browser.
6. Deploy the updated `src/outputs` files to Vercel.

The app supports email confirmation, sign-in, sign-out, password reset, and per-account library sync. Free accounts can track up to five series. The plan page displays ₹10 monthly, ₹27 for three months (10% off), and ₹90 for twelve months (25% off); paid checkout is not available yet. On first sign-in, the app offers to copy the old browser-only watchlist into the account. If the Supabase project or table is not configured, the app stays at the setup screen.
