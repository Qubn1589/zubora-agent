-- Safe Migration Script
-- Run this if you already have 'app_users' but want to add Zubora Meshi tables

-- 1. Create Zubora Meshi tables (Check existence first)
CREATE TABLE IF NOT EXISTS public.recipe_users (
    user_id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    line_user_id TEXT UNIQUE NOT NULL,
    display_name TEXT,
    cooking_skill_level TEXT,
    recipe_complexity TEXT DEFAULT 'quick',
    max_cooking_time INTEGER DEFAULT 30,
    goals TEXT[],
    servings_per_cook INTEGER DEFAULT 1,
    shopping_frequency TEXT,
    delivery_schedule TEXT DEFAULT 'weekly',
    disliked_ingredients TEXT[],
    favorite_genres TEXT[],
    suggested_baron_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

CREATE TABLE IF NOT EXISTS public.meal_plans (
    meal_id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID REFERENCES public.recipe_users(user_id) ON DELETE CASCADE,
    target_date DATE,
    meal_type TEXT,
    recipe_title TEXT,
    recipe_url TEXT,
    recipe_id TEXT,
    image_url TEXT,
    ingredients_text TEXT,
    status TEXT DEFAULT 'PLANNED',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

CREATE TABLE IF NOT EXISTS public.shopping_lists (
    list_id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID REFERENCES public.recipe_users(user_id) ON DELETE CASCADE,
    items JSONB,
    status TEXT DEFAULT 'ACTIVE',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- 2. Add Trigger for recipe_users if not exists
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_trigger WHERE tgname = 'update_recipe_users_updated_at') THEN
        CREATE TRIGGER update_recipe_users_updated_at 
        BEFORE UPDATE ON public.recipe_users 
        FOR EACH ROW 
        EXECUTE PROCEDURE update_updated_at_column();
    END IF;
END $$;

-- 3. Enable RLS for new tables
ALTER TABLE public.recipe_users ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.meal_plans ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.shopping_lists ENABLE ROW LEVEL SECURITY;

-- 4. Create Policies (ignore error if policy already exists)
DO $$
BEGIN
    BEGIN
        CREATE POLICY "Allow all access recipe_users" ON public.recipe_users FOR ALL USING (true) WITH CHECK (true);
    EXCEPTION WHEN duplicate_object THEN NULL; END;
    
    BEGIN
        CREATE POLICY "Allow all access meal_plans" ON public.meal_plans FOR ALL USING (true) WITH CHECK (true);
    EXCEPTION WHEN duplicate_object THEN NULL; END;

    BEGIN
        CREATE POLICY "Allow all access shopping_lists" ON public.shopping_lists FOR ALL USING (true) WITH CHECK (true);
    EXCEPTION WHEN duplicate_object THEN NULL; END;
END $$;
