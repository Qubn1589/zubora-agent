# n8n Setup Instructions for Zubora Meshi Agent
(Updated for Database V2 Schema)

## 1. Database Preparation (REQUIRED)
Before importing workflows, you must run the following SQL using the **Supabase SQL Editor**:

```sql
-- Helper View for n8n to fetch joined user data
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

GRANT SELECT ON public.v_zubora_active_users TO postgres, anon, authenticated, service_role;
```

*(This SQL is also available in `database/n8n_helper_view.sql`)*

### 1.2 Helper Function (REQUIRED)
You must also run this SQL function to handle user upserts safely:

```sql
-- (See database/n8n_helper_function.sql for full content)
-- This function is required for the "05_google_sheets_sync" workflow.
```

Please copy and run the contents of **`database/n8n_helper_function.sql`** in the Supabase SQL Editor.

## 2. Import Workflows
Import the updated JSON files in this folder into your n8n instance:
- `01_onboarding.json` (Handles User Linking)
- `02_generate_menu.json` (Generates Plans)
- `03_generate_shopping_list.json` (Generates Lists)
- `04_scheduled_shopping.json` (NEW: Scheduled Partial Shopping)

## 3. Configure Credentials in n8n
These credentials must be set up in the **n8n UI (Dashboard)**.

### A. Spoonacular API
1. Create a **"Query Auth"** credential.
2. Name: `Spoonacular API Key`
3. Parameter Name: `apiKey`
4. Value: `(Your Spoonacular API Key)`

### B. Supabase API
1. Create a **"Supabase API"** credential.
2. URL: `(Your Supabase Project URL)`
3. Key: `(Your Supabase Service Role Key)`

### C. LINE API
1. Create a **"Header Auth"** credential.
2. Name: `LINE Channel Token`
3. Parameter Name: `Authorization`
4. Value: `Bearer (Your LINE Channel Access Token)` (Include "Bearer " prefix)

## 4. Google Sheets Integration (New)
1. **Create a Google Form** with these questions (recommended):
   - **LINE User ID** (Short Answer) - *Important!*
   - **料理スキル** (Multiple Choice: 初心者, 普通, 上級者)
   - **レシピの好み** (Multiple Choice: 時短優先, 普通, こだわり)
   - **作る量** (Short Answer: Number)
   - **目標** (Checkboxes: 節約, ダイエット, 筋トレ, 時短)
   - **苦手な食材** (Short Answer: Comma separated)
   - **献立の配信頻度** (Multiple Choice: 毎日, 週3回, 週1回)
2. **Get the Form Link for Pre-filling**:
   - In Form Editor -> 3 dots menu -> **"Get pre-filled link"**.
   - Fill "123" in LINE User ID field -> "Get Link".
   - Copy link. Find `entry.XXXXXX` part for User ID.
   - Update `src/liff/zubora/app.js` with `GOOGLE_FORM_URL` (viewform version) and `USER_ID_ENTRY_FIELD`.
3. **Connect n8n**:
   - Import `05_google_sheets_sync.json`.
   - Setup "Google Sheets Trigger" with the Sheet connected to your form.
   - Verify Column Mappings in the "Map Columns" function node match your actual Sheet headers.
   - Activate workflow.

## 5. Activate Workflows
Toggle the **Active** switch to ON for all 4 workflows (plus the new Sheet Sync one).
