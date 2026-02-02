-- Database Schema (PostgreSQL / Supabase)
-- 2026-01-25 Updated: Restructured into Common / BARON / Zubora DBs

-- ==========================================
-- 1. Common DB (共通DB)
-- ==========================================

-- 1.1 共通ユーザー (common_users)
-- サービスの基盤となるユーザーテーブル。各サービスはこのIDを参照する。
CREATE TABLE public.common_users (
    user_id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    line_user_id TEXT UNIQUE NOT NULL,      -- LINEのユニークID
    display_name TEXT,                      -- LINEのユーザー名
    
    -- 各サービスフラグ
    is_baron_active BOOLEAN DEFAULT FALSE,  -- デートプラン提案エージェント利用状況
    is_zubora_active BOOLEAN DEFAULT FALSE, -- ずぼら飯エージェントの利用状況

    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- トリガー関数 (共通)
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = now();
    RETURN NEW;
END;
$$ language 'plpgsql';

CREATE TRIGGER update_common_users_updated_at BEFORE UPDATE ON public.common_users FOR EACH ROW EXECUTE PROCEDURE update_updated_at_column();


-- ==========================================
-- 2. BARON DB (Date Planning)
-- ==========================================

-- 2.1 BARONユーザープロファイル (baron_users)
-- common_users と 1:1 で紐付く
CREATE TABLE public.baron_users (
    user_id UUID PRIMARY KEY REFERENCES public.common_users(user_id) ON DELETE CASCADE,
    
    age INTEGER,                            -- 年齢
    relationship_status TEXT,               -- 交際ステータス（夫婦/婚約中/カップル/破局）
    area TEXT,                              -- よく行くエリア
    is_premium BOOLEAN DEFAULT FALSE,       -- プレミアムプラン登録フラグ
    stripe_customer_id TEXT,                -- Stripe ID
    anniversary_date DATE,                  -- パートナーとの記念日
    last_request_at TIMESTAMP WITH TIME ZONE,
    suggestion_status TEXT,
    
    -- 追加情報
    partner_name TEXT,                      -- パートナーの呼び名など
    vibe_preferences TEXT[],                -- 好みタグ

    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);
CREATE TRIGGER update_baron_users_updated_at BEFORE UPDATE ON public.baron_users FOR EACH ROW EXECUTE PROCEDURE update_updated_at_column();

-- 2.2 飲食店DB
CREATE TABLE public.restaurants (
    restaurant_id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    google_place_id TEXT UNIQUE,
    name TEXT NOT NULL,
    address TEXT,
    genre TEXT,
    budget_morning INTEGER,
    budget_lunch INTEGER,
    budget_dinner INTEGER,
    vibe_tags TEXT[],                       -- 雰囲気タグ
    tabelog_url TEXT,                       -- 食べログURL (アフィリエイト)
    google_rating NUMERIC(2, 1),
    image_urls TEXT[],
    latitude NUMERIC,
    longitude NUMERIC,
    closing_days TEXT[],
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- 2.3 ホテルDB
CREATE TABLE public.hotels (
    hotel_id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    google_place_id TEXT UNIQUE,
    name TEXT NOT NULL,
    address TEXT,
    genre TEXT,
    budget_per_night INTEGER,               -- 予算
    vibe_tags TEXT[],                       -- 雰囲気タグ
    ikkyu_url TEXT,                         -- 一休.com URL (アフィリエイト)
    google_rating NUMERIC(2, 1),
    image_urls TEXT[],
    latitude NUMERIC,
    longitude NUMERIC,
    check_in_time TIME,
    check_out_time TIME,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- 2.4 デートプラン履歴 (date_plans)
CREATE TABLE public.date_plans (
    plan_id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID REFERENCES public.common_users(user_id) ON DELETE CASCADE, -- common_usersを参照
    restaurant_id UUID REFERENCES public.restaurants(restaurant_id),
    hotel_id UUID REFERENCES public.hotels(hotel_id),
    
    proposal_text TEXT,                     -- 提案文章
    timetable_image_url TEXT,               -- タイムテーブル画像URL
    total_cost_estimate INTEGER,            -- 合計予算
    target_date DATE,                       -- デート日
    status TEXT DEFAULT 'PROPOSED',
    
    user_feedback_comment TEXT,
    user_feedback_rating INTEGER,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);


-- ==========================================
-- 3. Zubora DB (Solo Cooking Agent)
-- ==========================================

-- 3.1 ずぼら飯ユーザープロファイル (zubora_users)
-- common_users と 1:1 で紐付く
CREATE TABLE public.zubora_users (
    user_id UUID PRIMARY KEY REFERENCES public.common_users(user_id) ON DELETE CASCADE,
    
    dislike_foods TEXT[],                    -- 苦手な食べ物
    purpose TEXT[],                          -- 利用目的 (複数選択)
    
    cooking_skill_level TEXT,                -- 'beginner', 'intermediate', 'advanced'
    recipe_complexity TEXT DEFAULT 'quick',  -- 'quick', 'normal', 'elaborate'
    max_cooking_time INTEGER DEFAULT 30,     -- 分
    servings_per_cook INTEGER DEFAULT 1,     -- 1回で作る量
    shopping_frequency TEXT,                 -- 買い物頻度
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);
CREATE TRIGGER update_zubora_users_updated_at BEFORE UPDATE ON public.zubora_users FOR EACH ROW EXECUTE PROCEDURE update_updated_at_column();

-- 3.2 レシピDB (recipes)
-- 提案可能なレシピのマスターデータ
CREATE TABLE public.recipes (
    recipe_id TEXT PRIMARY KEY,              -- レシピユニークID (例: 楽天レシピID)
    name TEXT NOT NULL,                      -- レシピ名
    url TEXT,                                -- レシピURL
    time_minutes INTEGER,                    -- 調理時間(分)
    
    ingredients JSONB,                       -- 材料 (構造化データ)
    ingredients_text TEXT,                   -- 材料 (表示用テキスト)
    steps JSONB,                             -- 手順 (構造化データ)
    steps_text TEXT,                         -- 手順 (表示用テキスト)
    
    buy_list_items TEXT[],                   -- 買い物リスト用アイテム
    
    image_url TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- 3.3 献立履歴 (meal_plans)
CREATE TABLE public.meal_plans (
    meal_id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID REFERENCES public.common_users(user_id) ON DELETE CASCADE,
    recipe_id TEXT REFERENCES public.recipes(recipe_id), -- recipesテーブルを参照
    
    target_date DATE,                        -- いつ食べるか
    meal_type TEXT,                          -- 'dinner', 'lunch'
    status TEXT DEFAULT 'PLANNED',
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- 3.4 買い物リスト (shopping_lists)
CREATE TABLE public.shopping_lists (
    list_id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID REFERENCES public.common_users(user_id) ON DELETE CASCADE,
    
    items JSONB,                             -- [{'item': '人参', 'amount': '1本', 'checked': false}]
    status TEXT DEFAULT 'ACTIVE',
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);


-- ==========================================
-- 4. Security (RLS)
-- ==========================================
ALTER TABLE public.common_users ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.baron_users ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.zubora_users ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.date_plans ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.meal_plans ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.shopping_lists ENABLE ROW LEVEL SECURITY;

-- 開発用: 全アクセス許可 (本番時は適切なポリシーに変更すること)
CREATE POLICY "Allow all access common_users" ON public.common_users FOR ALL USING (true) WITH CHECK (true);
CREATE POLICY "Allow all access baron_users" ON public.baron_users FOR ALL USING (true) WITH CHECK (true);
CREATE POLICY "Allow all access zubora_users" ON public.zubora_users FOR ALL USING (true) WITH CHECK (true);
CREATE POLICY "Allow all access date_plans" ON public.date_plans FOR ALL USING (true) WITH CHECK (true);
CREATE POLICY "Allow all access meal_plans" ON public.meal_plans FOR ALL USING (true) WITH CHECK (true);
CREATE POLICY "Allow all access shopping_lists" ON public.shopping_lists FOR ALL USING (true) WITH CHECK (true);
