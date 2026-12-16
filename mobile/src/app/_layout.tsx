import { Stack } from 'expo-router';

// 未同意なら (onboarding) へ移すガードは、S01 の実装時に入れる
export default function RootLayout() {
  return (
    <Stack screenOptions={{ headerBackTitle: '戻る' }}>
      <Stack.Screen name="index" options={{ title: 'ホーム' }} />
      <Stack.Screen name="(onboarding)" options={{ headerShown: false }} />
      <Stack.Screen name="facility/[id]" options={{ title: '施設詳細' }} />
      <Stack.Screen name="plan" options={{ title: '入り方の提案' }} />
      <Stack.Screen name="session" options={{ title: 'セッション', gestureEnabled: false }} />
      <Stack.Screen name="review" options={{ title: '振り返り' }} />
    </Stack>
  );
}
