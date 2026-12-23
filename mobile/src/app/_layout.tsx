import { Stack } from 'expo-router';
import { ActivityIndicator, Pressable, StyleSheet, Text, View } from 'react-native';

import { AppSessionProvider, useAppSession } from '@/providers/app-session';

export default function RootLayout() {
  return (
    <AppSessionProvider>
      <RootNavigator />
    </AppSessionProvider>
  );
}

function RootNavigator() {
  const session = useAppSession();

  if (session.status === 'loading') {
    return (
      <View style={styles.center}>
        <ActivityIndicator size="large" />
      </View>
    );
  }

  if (session.status === 'error') {
    return (
      <View style={styles.center}>
        <Text style={styles.errorTitle}>サーバーにつながりませんでした</Text>
        <Text style={styles.errorDetail}>{session.message}</Text>
        <Pressable style={styles.button} onPress={session.retry}>
          <Text style={styles.buttonText}>もう一度試す</Text>
        </Pressable>
      </View>
    );
  }

  // 未同意のあいだは (onboarding) の同意画面（S01）だけを開ける
  return (
    <Stack screenOptions={{ headerBackTitle: '戻る' }}>
      <Stack.Protected guard={session.consented}>
        <Stack.Screen name="index" options={{ title: 'ホーム' }} />
        <Stack.Screen name="facility/[id]" options={{ title: '施設詳細' }} />
        <Stack.Screen name="plan" options={{ title: '入り方の提案' }} />
        <Stack.Screen name="session" options={{ title: 'セッション', gestureEnabled: false }} />
        <Stack.Screen name="review" options={{ title: '振り返り' }} />
      </Stack.Protected>
      <Stack.Screen name="(onboarding)" options={{ headerShown: false }} />
    </Stack>
  );
}

const styles = StyleSheet.create({
  center: { flex: 1, alignItems: 'center', justifyContent: 'center', gap: 12, padding: 24 },
  errorTitle: { fontSize: 18, fontWeight: '600' },
  errorDetail: { fontSize: 13, color: '#666', textAlign: 'center' },
  button: { marginTop: 8, backgroundColor: '#208AEF', borderRadius: 8, paddingHorizontal: 20, paddingVertical: 12 },
  buttonText: { color: '#fff', fontSize: 16, fontWeight: '600' },
});
