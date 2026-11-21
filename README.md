# Cafe POS

A mobile first point-of-sale web app for a small cafe. Staff take orders at the counter, orders can stay open while customers eat, and owners get sales reports and manage the menu.

## Features

### Version 1

- Menu of items with fixed prices, grouped into categories
- Combos with choices (e.g. a grilled sandwich + a cold coffee, customer picks one of each)
- Take an order, add or remove items, see a running total
- Orders can stay **open** while customers eat, then be marked **paid**
- Payment is only *recorded* (cash or UPI). No payment processing and no tax calculation, since prices already include tax
- Cancel an order with a note explaining why
- Login with roles: **owner** (menu, reports, everything) and **staff** (take orders only)
- Owner reports: sales by day, month and year, popular items, cash vs UPI split, number of orders
- Simple inventory list with a minimum threshold, so owners can see what needs restocking

## Tech stack

| Layer | Choice |
|---|---|
| **Frontend**| React with Shadcn |
| **Backend and database** | Supabase (Postgres, Auth) |
| **Hosting** | Vercel |

No custom server is needed for v1. The frontend talks to Supabase directly, and Row Level Security decides who can read or write what.

## Data model

| Table | Purpose |
|---|---|
| `profiles` | One row per login (`auth_id` matches the Supabase auth user), with `name`, `role`, `is_active` |
| `categories` | Menu categories |
| `menu_items` | Everything sold, including combos (`is_combo = true`) |
| `combo_slots` | The choices inside a combo (e.g. "Grilled sandwich", "Cold coffee"), with `min_choices` and `max_choices` |
| `combo_slot_options` | Which menu items can fill a slot, with an optional `extra_price` |
| `orders` | One row per customer order: `status`, `payment_method`, `created_by`, `created_at`, `paid_at`, `table_note` |
| `order_items` | The lines of an order. Combo choices are child lines that point to the combo line through `parent_item_id` |
| `inventory` | Standalone stock list: `name`, `stock_qty`, `unit`, `stock_threshold`, `last_restocked_at` |

**Enums**: `role` (owner, staff), `status` (open, paid, cancelled), `payment_method` (cash, upi).

### Design rules

- **Money is `decimal(10,2)`**, never a float. Totals are calculated in the database, not in JavaScript.
- **Order lines copy the item's name and price** at the time of sale, so changing a menu price never rewrites past orders. They also keep `menu_item_id` so reports can group by the real item.
- **Nothing that has been sold gets deleted.** Retire menu items, categories and staff with `is_active = false`, and cancel orders with `status = cancelled`.
- **A combo is ordered as one parent line (quantity 1) plus one child line per choice.** The parent carries the combo price; each child carries the option's `extra_price` (usually 0). An order total is the sum of `price × quantity` over all its lines.
- **Rules the structure can't enforce** (valid choices per slot, `min_choices` / `max_choices`, children belonging to the same order, only `is_combo` items having slots) are checked when an order is saved, using a database function.
- `in stock` is never stored. It is calculated by comparing `stock_qty` with `stock_threshold`.

## Getting started

### Prerequisites

- Node.js (current LTS)
- A free [Supabase](https://supabase.com) account and project

### Setup

1. Clone the repo and install dependencies:
   ```bash
   npm install
   ```
2. In Supabase, open the SQL editor and run the schema files in this order: enums, `categories`, `profiles`, `menu_items`, `combo_slots`, `combo_slot_options`, `orders`, `order_items`, `inventory`.
3. Create a `.env` file in the project root:
   ```
   VITE_SUPABASE_URL=your-project-url
   VITE_SUPABASE_ANON_KEY=your-anon-key
   ```
4. Start the dev server:
   ```bash
   npm run dev
   ```
