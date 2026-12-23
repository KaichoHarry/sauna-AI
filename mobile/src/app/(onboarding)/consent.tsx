import { router } from 'expo-router';
import { useState } from 'react';
import { Pressable, ScrollView, StyleSheet, Text, View } from 'react-native';

import { useReadySession } from '@/providers/app-session';

// S01 同意（design.md §4.1）。見た目はメンバーの UI 案が届いてから整える
// 文言では医療的な診断・効果を断定しない（CLAUDE.md）
export default function ConsentScreen() {
  const { consent } = useReadySession();
  const [agreed, setAgreed] = useState(false);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const onSubmit = async () => {
    setSaving(true);
    setError(null);
    try {
      await consent();
      router.replace('/profile');
    } catch (e) {
      setError(e instanceof Error ? e.message : '保存できませんでした');
      setSaving(false);
    }
  };

  return (
    <ScrollView contentInsetAdjustmentBehavior="automatic" contentContainerStyle={styles.container}>
      <Text style={styles.title}>sauna-AI へようこそ</Text>
      <Text style={styles.lead}>
        あなたの状況に合わせて、サウナ施設と入り方を提案するアプリです。はじめる前に、次の内容を確認してください。
      </Text>

      <Section title="位置情報について">
        おすすめの施設を探すために現在地を使います。現在地の座標そのものは保存せず、「自宅の近く」などの場所の種類と、登録した地点からの距離だけを保存します。登録した自宅・活動拠点の場所は、あなた本人しか見られません。
      </Section>

      <Section title="体調・入浴の記録について">
        疲れの具合、入浴の時間、ととのい度、不調の有無などを記録します。記録は、あなたへの提案と、提案のしくみの改善（学習）に使います。
      </Section>

      <Section title="ご注意ください">
        このアプリの提案は一般的な目安で、医療的な助言ではありません。体調に不安がある方や持病のある方は、医師に相談してから利用してください。入浴中に気分が悪くなったら、すぐに中止して休んでください。飲酒後の入浴は避けてください。
      </Section>

      <Pressable
        style={styles.checkRow}
        onPress={() => setAgreed((v) => !v)}
        accessibilityRole="checkbox"
        accessibilityState={{ checked: agreed }}>
        <View style={[styles.checkbox, agreed && styles.checkboxOn]}>
          {agreed && <Text style={styles.checkmark}>✓</Text>}
        </View>
        <Text style={styles.checkLabel}>上記の内容を確認し、同意します</Text>
      </Pressable>

      {error && <Text style={styles.error}>{error}</Text>}

      <Pressable
        style={[styles.button, (!agreed || saving) && styles.buttonDisabled]}
        disabled={!agreed || saving}
        onPress={onSubmit}>
        <Text style={styles.buttonText}>{saving ? '保存しています…' : 'はじめる'}</Text>
      </Pressable>
    </ScrollView>
  );
}

function Section({ title, children }: { title: string; children: string }) {
  return (
    <View style={styles.section}>
      <Text style={styles.sectionTitle}>{title}</Text>
      <Text style={styles.body}>{children}</Text>
    </View>
  );
}

const styles = StyleSheet.create({
  container: { padding: 24, gap: 16 },
  title: { fontSize: 24, fontWeight: '700' },
  lead: { fontSize: 15, lineHeight: 22 },
  section: { gap: 6 },
  sectionTitle: { fontSize: 16, fontWeight: '600' },
  body: { fontSize: 14, lineHeight: 21, color: '#333' },
  checkRow: { flexDirection: 'row', alignItems: 'center', gap: 12, paddingVertical: 8 },
  checkbox: {
    width: 28,
    height: 28,
    borderRadius: 6,
    borderWidth: 2,
    borderColor: '#208AEF',
    alignItems: 'center',
    justifyContent: 'center',
  },
  checkboxOn: { backgroundColor: '#208AEF' },
  checkmark: { color: '#fff', fontSize: 18, fontWeight: '700' },
  checkLabel: { fontSize: 15, flexShrink: 1 },
  error: { color: '#C62828', fontSize: 14 },
  button: { backgroundColor: '#208AEF', borderRadius: 10, paddingVertical: 16, alignItems: 'center' },
  buttonDisabled: { opacity: 0.4 },
  buttonText: { color: '#fff', fontSize: 17, fontWeight: '600' },
});
