import { supabase } from '@/lib/supabase';

/** 同意した日時（未同意なら null）を取得する。profiles の行がまだなければ null */
export async function fetchConsentedAt(userId: string): Promise<string | null> {
  const { data, error } = await supabase
    .from('profiles')
    .select('consented_at')
    .eq('user_id', userId)
    .maybeSingle();
  if (error) throw error;
  return data?.consented_at ?? null;
}

/** 同意を記録する（profiles の行がなければ作る）。保存した同意日時を返す */
export async function recordConsent(userId: string): Promise<string> {
  const consentedAt = new Date().toISOString();
  const { error } = await supabase
    .from('profiles')
    .upsert({ user_id: userId, consented_at: consentedAt }, { onConflict: 'user_id' });
  if (error) throw error;
  return consentedAt;
}
