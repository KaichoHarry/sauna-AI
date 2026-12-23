import { Stack } from 'expo-router';

import { useReadySession } from '@/providers/app-session';

export default function OnboardingLayout() {
  const { consented } = useReadySession();

  // 同意画面は未同意のときだけ、S02〜S04 は同意後だけ開ける
  return (
    <Stack screenOptions={{ headerBackTitle: '戻る' }}>
      <Stack.Protected guard={consented}>
        <Stack.Screen name="profile" options={{ title: 'プロフィール' }} />
        <Stack.Screen name="places" options={{ title: '場所の登録' }} />
        <Stack.Screen name="lifestyle" options={{ title: '生活パターン' }} />
      </Stack.Protected>
      <Stack.Protected guard={!consented}>
        <Stack.Screen name="consent" options={{ title: 'はじめに' }} />
      </Stack.Protected>
    </Stack>
  );
}
