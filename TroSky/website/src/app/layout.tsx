import type { Metadata, Viewport } from "next";
import { BackToTop } from "@/components/layout/BackToTop";
import { Footer } from "@/components/layout/Footer";
import { Navbar } from "@/components/layout/Navbar";
import { PageLoading } from "@/components/page/PageLoading";
import { Providers } from "@/components/providers";
import { cn } from "@/lib/cn";
import { jsonLd } from "@/lib/jsonLd";
import { siteMeta } from "@/lib/meta";
import { site } from "@/lib/site";
import { absoluteUrl } from "@/lib/structuredData";
import { inter, interLatinExt, jakarta, jakartaLatinExt } from "./fonts";
import "./globals.css";

export const metadata: Metadata = {
  metadataBase: new URL(site.url),
  title: { default: site.defaultTitle, template: "%s | TroSky" },
  description: site.description,
  applicationName: "TroSky",
  ...siteMeta,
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
  logo: absoluteUrl("/brand/icon.png"),
  ...(site.supportEmail || site.supportPhone
    ? {
        contactPoint: {
          "@type": "ContactPoint",
          contactType: "customer support",
          ...(site.supportEmail ? { email: site.supportEmail } : {}),
          // The international form: 059 900 5939 -> +233599005939.
          ...(site.supportPhone ? { telephone: site.supportPhone.replace(/\s/g, "").replace(/^0/, "+233") } : {}),
        },
      }
    : {}),
  ...(site.socials.length ? { sameAs: site.socials.map((s) => s.href) } : {}),
};

export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) {
  return (
    <html
      lang="en-GH"
      className={cn(inter.variable, interLatinExt.variable, jakarta.variable, jakartaLatinExt.variable)}
      suppressHydrationWarning
    >
      <head>
        {/* Marks that JavaScript runs (<html class="js">): .js-only content
            shows and .no-js-only content hides. */}
        <script dangerouslySetInnerHTML={{ __html: "document.documentElement.classList.add('js')" }} />
        <script type="application/ld+json" dangerouslySetInnerHTML={{ __html: jsonLd(organization) }} />
      </head>
      <body>
        <Providers>
          <Navbar />
          <main id="main" tabIndex={-1} className="outline-none">
            <PageLoading>{children}</PageLoading>
          </main>
          <Footer />
          <BackToTop />
        </Providers>
      </body>
    </html>
  );
}
