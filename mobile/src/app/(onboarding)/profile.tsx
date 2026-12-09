import { PlaceholderScreen } from '@/components/placeholder-screen';

export default function ProfileScreen() {
  return (
    <PlaceholderScreen
      id="S02"
      title="プロフィール登録"
      links={[{ href: '/places', label: '場所の登録へ' }]}
    />
  );
}
