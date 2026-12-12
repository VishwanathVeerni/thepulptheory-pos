/* Enums */
create type public.user_role as enum ('owner', 'staff');
create type public.order_status as enum ('paid','open','cancelled');
create type public.payment_method as enum ('cash','upi');


/* Tables  */

-- Categories
create table public.categories (
    id bigint generated always as identity primary key,
    name text not null,
    is_active boolean not null default true
);

-- Menu Items
create table public.menu_items (
    id bigint generated always as identity primary key,
    name text not null,
    category_id bigint not null references public.categories(id),
    price decimal(10,2) not null check (price >= 0),
    is_active boolean not null default true,
    is_combo boolean not null default false
);

-- Combo Slots
create table public.combo_slots (
    id bigint generated always as identity primary key,
    combo_id bigint not null references public.menu_items(id),
    name text not null,
    min_choices smallint not null default 1 ,
    max_choices smallint not null default 1
);


-- Combo Slot Options
create table public.combo_slot_options (
    id bigint generated always as identity primary key,
    slot_id bigint not null references public.combo_slots(id),
    menu_item_id bigint not null references public.menu_items(id),
    extra_price decimal(10,2) not null default 0 check (extra_price >= 0)
);


-- Profiles
create table public.profiles (
    id uuid primary key references auth.users(id) ,
    name text not null,
    role public.user_role not null,
    is_active boolean not null default true,
    created_at timestamptz not null default now()
);


-- Orders
create table public.orders (
    id bigint generated always as identity primary key,
    status public.order_status not null default 'open',
    payment_method public.payment_method,
    created_by uuid not null references public.profiles(id),
    created_at timestamptz not null default now(),
    paid_at timestamptz,
    table_note text,
    cancel_note text
);


-- Order Items
create table public.order_items (
    id bigint generated always as identity primary key,
    order_id bigint not null references public.orders(id),
    menu_item_id bigint not null references public.menu_items(id),
    parent_item_id bigint references public.order_items(id),
    name text not null,
    price decimal(10,2) not null check (price >= 0),
    quantity smallint not null check (quantity > 0)
);


-- Inventory
create table public.inventory (
    id bigint generated always as identity primary key,
    name text not null,
    stock_qty decimal(10,2) not null default 0 check (stock_qty >= 0),
    stock_threshold decimal(10,2) not null default 0 check (stock_threshold >= 0),
    unit text not null,
    last_restocked_at timestamptz 
);

/* Indexes */
create index idx_orders_status on public.orders(status);
create index idx_orders_created_by on public.orders(created_by);
create index idx_orders_created_at on public.orders(created_at);

create index idx_order_items_order_id on public.order_items(order_id);
create index idx_order_items_menu_item_id on public.order_items(menu_item_id);
create index idx_order_items_parent_item_id on public.order_items(parent_item_id);

create index idx_menu_items_category_id on public.menu_items(category_id);

create index idx_combo_slots_combo_id on public.combo_slots(combo_id);

/* Unique Indexes */
create unique index idx_categories_name on public.categories(lower(trim(name)));
create unique index idx_menu_items_name on public.menu_items(lower(trim(name)));
create unique index idx_combo_slots_combo_name on public.combo_slots(combo_id, lower(trim(name)));
create unique index idx_combo_slots_options_unique on public.combo_slot_options(slot_id, menu_item_id);
create unique index idx_inventory_name on public.inventory(lower(trim(name)));


/* Constraints */
alter table public.orders 
    add constraint chk_orders_payment_status_consistency check (
        (
            status = 'open'
            and payment_method is null
            and paid_at is null
        )
        or
        (
            status = 'paid'
            and payment_method is not null
            and paid_at is not null
        )
        or
        (
            -- When an order is cancelled after either it was open or paid 
            status = 'cancelled'
            and (
                (payment_method is null and paid_at is null)
                or 
                (payment_method is not null and paid_at is not null)
            )
        )
    );

alter table public.combo_slots 
    add constraint chk_combo_slots_choices check (
        min_choices >= 0
        and max_choices >= 1
        and min_choices <= max_choices
    );