import { getActiveSession } from '@/lib/auth';
import { AdminDashboard } from '@/components/AdminDashboard';

export const dynamic = 'force-dynamic';

export default async function HomePage() {
  const session = await getActiveSession();
  return (
    <AdminDashboard
      initialAuthenticated={session.authenticated}
      ownerEmail={session.email}
      passwordEnforced={session.passwordEnforced}
    />
  );
}
