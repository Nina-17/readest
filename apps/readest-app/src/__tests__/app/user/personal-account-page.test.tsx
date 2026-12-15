// @vitest-environment happy-dom
// Personal fork (Nina-17/readest): the apps sign in to the official account for
// stats sync (D-13), but its Account page shows no plans, purchases, gift cards
// or shared links when self-hosted (D-15).
import type { ComponentProps } from 'react';
import { cleanup, render, screen } from '@testing-library/react';
import { afterEach, expect, it, vi } from 'vitest';
import ProfilePage from '@/app/user/page';
import type AccountActions from '@/app/user/components/AccountActions';

type AccountActionsProps = ComponentProps<typeof AccountActions>;

const mocks = vi.hoisted(() => ({
  actions: {} as AccountActionsProps,
  aiCredits: null as { name: string } | null,
  params: new URLSearchParams(),
  router: { push: vi.fn(), replace: vi.fn(), back: vi.fn() },
}));

vi.mock('next/navigation', () => ({ useSearchParams: () => mocks.params }));
vi.mock('@/hooks/useAppRouter', () => ({ useAppRouter: () => mocks.router }));
vi.mock('@/store/readerStore', () => ({
  useReaderStore: { getState: () => ({ viewStates: {} }) },
}));
vi.mock('@/context/EnvContext', () => ({ useEnv: () => ({ appService: { hasIAP: true } }) }));
vi.mock('@/context/AuthContext', () => ({
  useAuth: () => ({
    token: 'test-token',
    user: { email: 'reader@example.test', user_metadata: {} },
    refresh: vi.fn(),
  }),
}));
vi.mock('@/hooks/useTheme', () => ({ useTheme: vi.fn() }));
vi.mock('@/store/themeStore', () => ({ useThemeStore: () => ({}) }));
vi.mock('@/hooks/useQuotaStats', () => ({
  useQuotaStats: () => ({ quotas: [], userProfilePlan: 'free', customizationPurchased: false }),
}));
vi.mock('@/hooks/useAICredits', () => ({ useAICredits: () => mocks.aiCredits }));
vi.mock('@/hooks/useTranslation', () => ({ useTranslation: () => (key: string) => key }));
vi.mock('@/hooks/useUserActions', () => ({ useUserActions: () => ({ signingOut: false }) }));
vi.mock('@/hooks/useAvailablePlans', () => ({
  useAvailablePlans: () => ({ availablePlans: [], iapAvailable: true }),
}));
vi.mock('@/utils/nav', () => ({ navigateBackFromProfile: vi.fn() }));
vi.mock('@/utils/event', () => ({ eventDispatcher: { dispatch: vi.fn() } }));
vi.mock('@/services/environment', () => ({ isTauriAppPlatform: () => false }));
vi.mock('@/libs/payment/iap/client', () => ({}));
vi.mock('@/libs/payment/stripe/client', () => ({}));
vi.mock('@/libs/payment/gift/client', () => ({
  claimGiftCards: vi.fn().mockResolvedValue(0),
  fetchGiftPrices: vi.fn().mockResolvedValue([]),
  fetchGiftCards: vi.fn().mockResolvedValue({ giftPlan: 'free', giftActiveUntil: null }),
}));
vi.mock('@/components/LegalLinks', () => ({ default: () => null }));
vi.mock('@/components/Spinner', () => ({ default: () => null }));
vi.mock('@/components/Toast', () => ({ Toast: () => null }));
vi.mock('@/app/user/components/Header', () => ({
  default: ({ onGoBack }: { onGoBack: () => void }) => (
    <button type='button' onClick={onGoBack}>
      Go Back
    </button>
  ),
}));
vi.mock('@/app/user/components/UserInfo', () => ({ default: () => null }));
vi.mock('@/app/user/components/UsageStats', () => ({
  default: ({ quotas }: { quotas: { name: string }[] }) => (
    <>
      <div>usage stats</div>
      <div>{quotas.map((q) => q.name).join(',')}</div>
    </>
  ),
}));
vi.mock('@/app/user/components/PlansComparison', () => ({
  default: () => <div>plans comparison</div>,
}));
vi.mock('@/app/user/components/PlansFaq', () => ({ default: () => <div>plans faq</div> }));
vi.mock('@/app/user/components/AccountActions', () => ({
  default: (props: AccountActionsProps) => {
    mocks.actions = props;
    return null;
  },
}));
vi.mock('@/app/user/components/StorageManager', () => ({ default: () => null }));
vi.mock('@/app/user/components/SharedLinksSection', () => ({
  default: () => <div>shared links section</div>,
}));
vi.mock('@/app/user/components/SyncPassphraseSection', () => ({
  SyncPassphraseSection: () => null,
}));
vi.mock('@/app/user/components/SyncDevicesSection', () => ({ SyncDevicesSection: () => null }));
vi.mock('@/app/user/components/SyncCategoriesSection', () => ({
  SyncCategoriesSection: () => <div>sync categories section</div>,
}));
vi.mock('@/app/user/components/Checkout', () => ({ default: () => null }));
vi.mock('@/app/user/components/gift/GiftCardsSection', () => ({ default: () => null }));

afterEach(() => {
  cleanup();
  vi.unstubAllEnvs();
});

const renderAccountPage = () => {
  mocks.params = new URLSearchParams({ redirect: '/library' });
  render(<ProfilePage />);
};

it('hides plans, purchases, gift cards and shared links when self-hosted', () => {
  vi.stubEnv('SELF_HOSTED', 'true');
  renderAccountPage();

  expect(screen.queryByText('plans comparison')).toBeNull();
  expect(screen.queryByText('plans faq')).toBeNull();
  expect(mocks.actions.iapAvailable).toBe(false);
  expect(mocks.actions.onRedeemGiftCard).toBeUndefined();
  expect(mocks.actions.onManageSharedLinks).toBeUndefined();
  expect(mocks.actions.onManageSync).toBeDefined();
  expect(mocks.actions.onManageStorage).toBeDefined();
});

it('keeps them on the official build', () => {
  vi.stubEnv('SELF_HOSTED', '');
  vi.stubEnv('NEXT_PUBLIC_SELF_HOSTED', '');
  renderAccountPage();

  expect(screen.getByText('plans comparison')).toBeTruthy();
  expect(screen.getByText('plans faq')).toBeTruthy();
  expect(mocks.actions.iapAvailable).toBe(true);
  expect(mocks.actions.onRedeemGiftCard).toBeDefined();
  expect(mocks.actions.onManageSharedLinks).toBeDefined();
});
