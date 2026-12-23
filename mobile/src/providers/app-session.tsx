import { createContext, use, useCallback, useEffect, useState, type ReactNode } from 'react';

import { fetchConsentedAt, recordConsent } from '@/lib/profile';
import { ensureSignedIn } from '@/lib/supabase';

type AppSession =
  | { status: 'loading' }
  | { status: 'error'; message: string; retry: () => void }
  | {
      status: 'ready';
      userId: string;
      consented: boolean;
      /** 同意を保存し、consented を true にする */
      consent: () => Promise<void>;
    };

const AppSessionContext = createContext<AppSession | null>(null);

/**
 * 起動時に匿名ログインし（未ログインなら新しく作る）、同意済みかどうかを読み込む。
 * ログインの状態は AsyncStorage に残るので、2回目以降は同じユーザーのまま。
 */
export function AppSessionProvider({ children }: { children: ReactNode }) {
  const [state, setState] = useState<
    | { status: 'loading' }
    | { status: 'error'; message: string }
    | { status: 'ready'; userId: string; consented: boolean }
  >({ status: 'loading' });
  const [attempt, setAttempt] = useState(0);

  useEffect(() => {
    let cancelled = false;
    (async () => {
      try {
        const userId = await ensureSignedIn();
        const consentedAt = await fetchConsentedAt(userId);
        if (!cancelled) setState({ status: 'ready', userId, consented: consentedAt !== null });
      } catch (e) {
        if (!cancelled) setState({ status: 'error', message: toMessage(e) });
      }
    })();
    return () => {
      cancelled = true;
    };
  }, [attempt]);

  const retry = useCallback(() => {
    setState({ status: 'loading' });
    setAttempt((n) => n + 1);
  }, []);

  const consent = useCallback(async () => {
    if (state.status !== 'ready') return;
    await recordConsent(state.userId);
    setState({ ...state, consented: true });
  }, [state]);

  let value: AppSession;
  if (state.status === 'ready') value = { ...state, consent };
  else if (state.status === 'error') value = { ...state, retry };
  else value = state;

  return <AppSessionContext value={value}>{children}</AppSessionContext>;
}

export function useAppSession(): AppSession {
  const value = use(AppSessionContext);
  if (!value) throw new Error('useAppSession は AppSessionProvider の内側で使う');
  return value;
}

/** ready のときだけ使える画面向け（同意画面など） */
export function useReadySession() {
  const session = useAppSession();
  if (session.status !== 'ready') throw new Error('セッションの準備ができていません');
  return session;
}

function toMessage(e: unknown): string {
  if (e instanceof Error) return e.message;
  if (typeof e === 'object' && e !== null && 'message' in e) return String(e.message);
  return String(e);
}
