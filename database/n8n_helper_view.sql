-- Helper View for n8n Workflows to easily fetch Zubora User profile + LINE ID
-- Run this in Supabase SQL Editor

CREATE OR REPLACE VIEW public.v_zubora_active_users AS
SELECT
  c.user_id,
  c.line_user_id,
  c.display_name,
  z.cooking_skill_level,
  z.recipe_complexity,
  z.max_cooking_time,
  z.dislike_foods,
  z.purpose,
  z.shopping_frequency,
  z.servings_per_cook
FROM
  public.common_users c
JOIN
  public.zubora_users z ON c.user_id = z.user_id
WHERE
  c.is_zubora_active = TRUE;

-- Grant access to the view (if using service role, this might be auto, but good to be safe)
GRANT SELECT ON public.v_zubora_active_users TO postgres, anon, authenticated, service_role;
