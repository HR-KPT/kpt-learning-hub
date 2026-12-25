// KPT Learning Hub — public browser configuration
// Project URL is safe to include in browser code.
// Paste the complete sb_publishable_... key from Supabase Settings → API Keys.
// NEVER paste an sb_secret_... or service_role key here.
export const SUPABASE_URL = 'https://pwcrcydizapkjmarnxpr.supabase.co';
export const SUPABASE_PUBLISHABLE_KEY = 'PASTE_COMPLETE_SB_PUBLISHABLE_KEY_HERE';

export const isSupabaseConfigured =
  SUPABASE_URL.startsWith('https://') &&
  SUPABASE_PUBLISHABLE_KEY.startsWith('sb_publishable_');
