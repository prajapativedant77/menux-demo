# MenuX database setup

This folder contains the first shared-database foundation for MenuX.

## What this prepares
- Separate restaurants (tenants)
- Staff membership and roles
- Tables with permanent QR tokens
- Categories and menu items
- Orders and order items
- Row Level Security (RLS) so signed-in staff can only manage their restaurant

## Setup
1. Create a Supabase project.
2. Open **SQL Editor** in that project.
3. Run `schema.sql`.
4. Create the first restaurant and its owner membership using a trusted server-side/admin setup. Do not expose a service-role key in website JavaScript.
5. Configure authentication for staff.

## Important: customer ordering is not enabled yet
The public browser must not be allowed to choose trusted prices or submit arbitrary totals. Before connecting the customer cart, implement a server-side Supabase Edge Function or carefully validated RPC that:
- accepts a table QR token and requested item IDs/quantities;
- checks the restaurant and table are active;
- checks every item belongs to that restaurant and is available;
- calculates prices and total on the server;
- creates the order and item snapshots in one transaction;
- rate-limits and validates requests.

Until that secure order endpoint and staff login are implemented, the current MenuX site remains a local-browser demo. This schema alone does not make orders sync between devices.

## Money format
Prices use integer paise (₹1 = 100 paise) to avoid decimal rounding errors.

## Security notes
- Never put a Supabase service-role/secret key in `index.html`.
- A browser may use only the project's publishable/anon key, with RLS enabled.
- Do not use real customer data for testing until access controls and order validation are reviewed.
