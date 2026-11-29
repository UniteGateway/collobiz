'use client';
import { Screen } from '@/components/Screen';
import { BieFeed } from '@/components/BieFeed';

/** COLLABIZ Business Intelligence Engine: today's opportunities from official sources, ranked for the member. */
export default function DiscoverPage() {
  return (
    <Screen page={{ key: 'discover', title: 'Discover', access: 'partner' }} header={false}>
      <BieFeed />
    </Screen>
  );
}
