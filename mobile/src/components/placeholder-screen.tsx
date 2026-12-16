import { Link, type Href } from 'expo-router';
import { StyleSheet, Text, View } from 'react-native';

type Props = {
  /** 画面ID（design.md §4.1） */
  id: string;
  title: string;
  /** 次の画面への仮リンク（画面遷移の確認用） */
  links?: { href: Href; label: string }[];
};

/** 画面を実装するまでの仮の表示 */
export function PlaceholderScreen({ id, title, links = [] }: Props) {
  return (
    <View style={styles.container}>
      <Text style={styles.id}>{id}</Text>
      <Text style={styles.title}>{title}</Text>
      {links.map((link) => (
        <Link key={link.label} href={link.href} style={styles.link}>
          {link.label} →
        </Link>
      ))}
    </View>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, alignItems: 'center', justifyContent: 'center', gap: 12, padding: 24 },
  id: { fontSize: 14, color: '#888' },
  title: { fontSize: 22, fontWeight: '600' },
  link: { fontSize: 16, color: '#208AEF', marginTop: 8 },
});
