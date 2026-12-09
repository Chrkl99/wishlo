import type { Metadata, Viewport } from "next";
import { headers } from "next/headers";
import { messages, pickLocale } from "@/lib/i18n";
import "./globals.css";

export const metadata: Metadata = {
  title: "Wishlo",
  robots: { index: false, follow: false },
};

export const viewport: Viewport = { themeColor: "#8C2F6B", width: "device-width", initialScale: 1 };

export default async function RootLayout({ children }: { children: React.ReactNode }) {
  const locale = pickLocale((await headers()).get("accept-language"));
  const t = messages[locale];
  return (
    <html lang={locale}>
      <body>
        <header className="topbar">
          <span className="brand" aria-label={t.appName}>
            <span className="brand-mark" aria-hidden="true" />
            {t.appName}
          </span>
        </header>
        <main className="page">{children}</main>
        <footer className="footer">{t.footer}</footer>
      </body>
    </html>
  );
}
