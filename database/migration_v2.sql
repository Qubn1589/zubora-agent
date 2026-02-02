-- Migration Script: v1 (app_users/recipe_users) -> v2 (common_users/baron_users/zubora_users)
-- Run this script AFTER creating the new tables defined in schema.sql.
-- Note: schema.sql uses CREATE TABLE without IF NOT EXISTS for some tables, so you may need to adjust this depending on how you apply the schema changes.
-- This script assumes the new tables (common_users, etc.) have been created.

BEGIN;

-- 1. Migrate BARON Users to Common Users
--    We map app_users -> common_users
INSERT INTO public.common_users (user_id, line_user_id, display_name, is_baron_active, is_zubora_active, created_at, updated_at)
SELECT 
    user_id, 
    line_user_id, 
    display_name, 
    TRUE as is_baron_active, 
    FALSE as is_zubora_active,
    created_at,
    updated_at
FROM public.app_users
ON CONFLICT (line_user_id) DO NOTHING;

-- 2. Migrate Zubora Users to Common Users
--    We map recipe_users -> common_users (Merging if LINE ID exists)
INSERT INTO public.common_users (user_id, line_user_id, display_name, is_baron_active, is_zubora_active, created_at, updated_at)
SELECT 
    user_id, 
    line_user_id, 
    display_name, 
    FALSE, 
    TRUE,
    created_at,
    updated_at
FROM public.recipe_users
ON CONFLICT (line_user_id) 
DO UPDATE SET is_zubora_active = TRUE;

-- 3. Migrate BARON Profile Data
INSERT INTO public.baron_users (
    user_id, 
    age, 
    relationship_status, 
    area, 
    is_premium, 
    stripe_customer_id, 
    anniversary_date, 
    last_request_at, 
    suggestion_status, 
    partner_name, 
    vibe_preferences, 
    created_at, 
    updated_at
)
SELECT 
    c.user_id,
    a.age,
    a.relationship_status,
    a.area,
    a.is_premium,
    a.stripe_customer_id,
    a.anniversary_date,
    a.last_request_at,
    a.suggestion_status,
    a.partner_name,
    a.vibe_preferences,
    a.created_at,
    a.updated_at
FROM public.app_users a
JOIN public.common_users c ON a.line_user_id = c.line_user_id;

-- 4. Migrate Zubora Profile Data
--    Mapping:
--      disliked_ingredients -> dislike_foods
--      goals -> purpose
INSERT INTO public.zubora_users (
    user_id, 
    dislike_foods, 
    purpose, 
    cooking_skill_level, 
    recipe_complexity, 
    max_cooking_time, 
    servings_per_cook, 
    shopping_frequency, 
    created_at, 
    updated_at
)
SELECT 
    c.user_id,
    r.disliked_ingredients, 
    r.goals,
    r.cooking_skill_level,
    r.recipe_complexity,
    r.max_cooking_time,
    r.servings_per_cook,
    r.shopping_frequency,
    r.created_at,
    r.updated_at
FROM public.recipe_users r
JOIN public.common_users c ON r.line_user_id = c.line_user_id;

COMMIT;
