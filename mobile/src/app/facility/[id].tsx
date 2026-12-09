import { useLocalSearchParams } from 'expo-router';

import { PlaceholderScreen } from '@/components/placeholder-screen';

export default function FacilityScreen() {
  const { id } = useLocalSearchParams<{ id: string }>();
  return (
    <PlaceholderScreen
      id="S06"
      title={`施設詳細・チェックイン（${id}）`}
      links={[{ href: '/plan', label: '入り方を見る' }]}
    />
  );
}
