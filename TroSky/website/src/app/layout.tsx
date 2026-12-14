import type { Metadata, Viewport } from "next";
import { BackToTop } from "@/components/layout/BackToTop";
import { Footer } from "@/components/layout/Footer";
import { Navbar } from "@/components/layout/Navbar";
import { Providers } from "@/components/providers";
import { cn } from "@/lib/cn";
import { jsonLd } from "@/lib/jsonLd";
import { site } from "@/lib/site";
import { inter, interLatinExt, jakarta, jakartaLatinExt } from "./fonts";
import "./globals.css";

export const metadata: Metadata = {
  metadataBase: new URL(site.url),
  title: { default: `TroSky: ${site.tagline}`, template: "%s | TroSky" },
  description: site.description,
  applicationName: "TroSky",
  openGraph: { type: "website", siteName: "TroSky", locale: "en_GH" },
  icons: { icon: "/brand/icon.png", apple: "/brand/apple-icon.png" },
};

export const viewport: Viewport = {
  themeColor: [
    { media: "(prefers-color-scheme: light)", color: "#ffffff" },
    { media: "(prefers-color-scheme: dark)", color: "#0d1f35" },
  ],
};

const organization = {
  "@context": "https://schema.org",
  "@type": "Organization",
  name: "TroSky",
  url: site.url,
  slogan: site.tagline,
  areaServed: { "@type": "Country", name: "Ghana" },
};

export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) {
  return (
    <html
      lang="en-GH"
      className={cn(inter.variable, interLatinExt.variable, jakarta.variable, jakartaLatinExt.variable)}
      suppressHydrationWarning
    >
      <head>
        {/* Marks that JavaScript runs, so scroll-reveal may hide content until
            it is revealed. Without JS nothing is ever hidden. */}
        <script dangerouslySetInnerHTML={{ __html: "document.documentElement.classList.add('js')" }} />
        <script type="application/ld+json" dangerouslySetInnerHTML={{ __html: jsonLd(organization) }} />
      </head>
      <body>
        <Providers>
          <Navbar />
          <main id="main" tabIndex={-1} className="outline-none">
            {children}
          </main>
          <Footer />
          <BackToTop />
        </Providers>
      </body>
    </html>
  );
}
