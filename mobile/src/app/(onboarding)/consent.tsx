import { PlaceholderScreen } from '@/components/placeholder-screen';

export default function ConsentScreen() {
  return (
    <PlaceholderScreen
      id="S01"
      title="同意"
      links={[{ href: '/profile', label: 'プロフィール登録へ' }]}
    />
  );
}
