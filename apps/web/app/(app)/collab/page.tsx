'use client';
import { Screen } from '@/components/Screen';
import { CollabFinder } from '@/components/CollabFinder';

/** COLLAB — the Smart Collab Finder: the one entry point to every collaboration on COLLABIZ. */
export default function CollabPage() {
  return (
    <Screen page={{ key: 'collab', title: 'Collab', access: 'partner' }} header={false}>
      <CollabFinder />
    </Screen>
  );
}
