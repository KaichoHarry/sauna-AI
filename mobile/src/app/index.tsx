import { PlaceholderScreen } from '@/components/placeholder-screen';

export default function HomeScreen() {
  return (
    <PlaceholderScreen
      id="S05"
      title="今のあなたにおすすめのサウナ"
      links={[
        { href: '/facility/dummy', label: '施設詳細（仮）へ' },
        { href: '/consent', label: '初期登録（S01）へ' },
      ]}
    />
  );
}
