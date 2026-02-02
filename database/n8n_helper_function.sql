-- Helper Function for n8n to upsert Zubora User (and Common User) transactionally
-- This replaces the complex logic in n8n

CREATE OR REPLACE FUNCTION public.upsert_zubora_user(
    p_line_user_id TEXT,
    p_display_name TEXT,
    p_cooking_skill_level TEXT,
    p_recipe_complexity TEXT,
    p_servings_per_cook INTEGER,
    p_purpose TEXT[],
    p_dislike_foods TEXT[],
    p_shopping_frequency TEXT
)
RETURNS JSONB
LANGUAGE plpgsql
AS $$
DECLARE
    v_user_id UUID;
BEGIN
    -- 1. Upsert Common User
    INSERT INTO public.common_users (line_user_id, display_name, is_zubora_active)
    VALUES (p_line_user_id, p_display_name, TRUE)
    ON CONFLICT (line_user_id)
    DO UPDATE SET 
        display_name = EXCLUDED.display_name,
        is_zubora_active = TRUE,
        updated_at = now()
    RETURNING user_id INTO v_user_id;

    -- 2. Upsert Zubora User
    INSERT INTO public.zubora_users (
        user_id, 
        cooking_skill_level, 
        recipe_complexity, 
        servings_per_cook, 
        purpose, 
        dislike_foods, 
        shopping_frequency,
        created_at,
        updated_at
    )
    VALUES (
        v_user_id,
        p_cooking_skill_level,
        p_recipe_complexity,
        p_servings_per_cook,
        p_purpose,
        p_dislike_foods,
        p_shopping_frequency,
        now(),
        now()
    )
    ON CONFLICT (user_id)
    DO UPDATE SET
        cooking_skill_level = EXCLUDED.cooking_skill_level,
        recipe_complexity = EXCLUDED.recipe_complexity,
        servings_per_cook = EXCLUDED.servings_per_cook,
        purpose = EXCLUDED.purpose,
        dislike_foods = EXCLUDED.dislike_foods,
        shopping_frequency = EXCLUDED.shopping_frequency,
        updated_at = now();

    RETURN jsonb_build_object(
        'success', true,
        'user_id', v_user_id
    );
END;
$$;
