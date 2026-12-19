import { createClient } from "@supabase/supabase-js";
const url = import.meta.env.VITE_SUPABASE_URL || "https://ftytphhrzzfkppfzdeoo.supabase.co";
const key = import.meta.env.VITE_SUPABASE_ANON_KEY || "sb_publishable_vvyBCP8IvDmlhZinWiyoug_a_tq4H8q";
export const supabase = createClient(url, key);
export const isCloudConfigured = Boolean(supabase);