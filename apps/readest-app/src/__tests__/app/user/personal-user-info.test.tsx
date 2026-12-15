// @vitest-environment happy-dom
// Personal fork (Nina-17/readest): the Account page header shows the fork's
// signature instead of the official plan name when self-hosted, and no "-"
// placeholder for an account without a display name.
import { cleanup, render, screen } from '@testing-library/react';
import { afterEach, expect, it, vi } from 'vitest';
import UserInfo from '@/app/user/components/UserInfo';
import type { PlanDetails } from '@/app/user/utils/plan';

vi.mock('@/hooks/useTranslation', () => ({ useTranslation: () => (key: string) => key }));

const plan = { name: 'Free Plan', color: '' } as PlanDetails;

afterEach(() => {
  cleanup();
  vi.unstubAllEnvs();
});

it('shows the signature instead of the plan name when self-hosted', () => {
  vi.stubEnv('SELF_HOSTED', 'true');
  render(<UserInfo userFullName='' userEmail='reader@example.test' planDetails={plan} />);

  expect(screen.getByText("Nina's Readest")).toBeTruthy();
  expect(screen.queryByText('Free Plan')).toBeNull();
});

it('keeps the plan name on the official build', () => {
  vi.stubEnv('SELF_HOSTED', '');
  vi.stubEnv('NEXT_PUBLIC_SELF_HOSTED', '');
  render(<UserInfo userFullName='' userEmail='reader@example.test' planDetails={plan} />);

  expect(screen.getByText('Free Plan')).toBeTruthy();
});

it('shows no name heading when the account has no display name', () => {
  render(<UserInfo userFullName='' userEmail='reader@example.test' planDetails={plan} />);

  expect(screen.queryByRole('heading')).toBeNull();
});
