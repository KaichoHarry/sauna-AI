import { PlaceholderScreen } from '@/components/placeholder-screen';

export default function SessionScreen() {
  return (
    <PlaceholderScreen
      id="S08"
      title="セッション"
      links={[{ href: '/review', label: '終了して振り返りへ' }]}
    />
  );
}
