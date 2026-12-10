# Estat3.00 · Try to sell this plot twice

Live: https://estat3-bice.vercel.app (stage screen: /stage.html)

A public page for one plot of land in Mauritania. This demo is the reservation lock: tap Reserve and the plot is held for 60 seconds. "Sell again" plays a second buyer, who is refused instantly, and the refusal lands in an append-only ledger.

Built at Supabase x WeWeb Builder Day.

## How it works

- `reserve_plot` (Postgres function, called as RPC) checks and reserves in one atomic statement. Two simultaneous taps: the row lock makes one win, the other is refused.
- `attempts` is append-only: public can read, nobody can write directly (Row Level Security), only the function adds rows.
- Holds expire after 60 seconds judged by database time. No scheduled job.
- No login: each browser gets a random visitor id and its own demo plot. The jury uses the shared `jury` plot.
- `stage.html` listens to the ledger through Supabase Realtime and falls back to polling if live updates drop.

## Files

- `supabase.sql`: tables, RLS, view, function, Realtime
- `index.html`: voter page (`?plot=jury` opens the jury plot)
- `stage.html`: stage screen with live ledger, refusal counter and QR code
- `config.js`: Supabase project URL and publishable key (public by design)
# estat3
Estat3.00 - try to sell this plot twice. Supabase x WeWeb Builder Day.
