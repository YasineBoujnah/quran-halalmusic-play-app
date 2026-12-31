import type { Metadata } from 'next';
import { Plus_Jakarta_Sans } from 'next/font/google';
import './globals.css';

const jakarta = Plus_Jakarta_Sans({
  subsets: ['latin'],
  weight: ['400', '500', '600', '700', '800'],
  variable: '--font-sans',
});

export const metadata: Metadata = {
  title: 'Sakinah Admin — Control Center',
  description:
    'Manage Sakinah subscriptions, user accounts, audio catalog, Google AdMob monetization, and live analytics.',
  icons: {
    icon: '/favicon.png',
    apple: '/app-icon.png',
  },
};

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html lang="en" className={`${jakarta.variable} dark`}>
      <body className="min-h-screen bg-obsidian font-sans text-ink antialiased selection:bg-jade/25 selection:text-ink">
        {children}
      </body>
    </html>
  );
}
