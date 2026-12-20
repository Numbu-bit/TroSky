import { Apple, Smartphone } from "lucide-react";
import { AppPhones } from "@/components/page/AppPhones";
import { ClosingCta } from "@/components/page/ClosingCta";
import { ButtonLink } from "@/components/ui/Button";
import { site } from "@/lib/site";

const passengerBody =
  "Find a trotro, minibus or bus travelling in your direction, book one seat and pay only for the distance you travel.";

/**
 * The closing call to action: get the app (#get-the-app). Store buttons
 * appear once TroSky supplies the store links (site.ts); until then a clearly
 * marked placeholder stands in their place, listed in docs/content-needed.md.
 * With `phones`, three screens of the app stand beside the text (home page).
 */
export function GetTheApp({
  title = "Get the app",
  body = passengerBody,
  phones = false,
}: {
  title?: string;
  body?: string;
  phones?: boolean;
}) {
  const stores = [
    site.playStoreUrl && { href: site.playStoreUrl, label: "Get it on Google Play", icon: Smartphone },
    site.appStoreUrl && { href: site.appStoreUrl, label: "Download on the App Store", icon: Apple },
  ].filter((s): s is { href: string; label: string; icon: typeof Apple } => Boolean(s));

  return (
    <ClosingCta id="get-the-app" title={title} body={body} art={phones ? <AppPhones /> : undefined}>
      {stores.length > 0 ? (
        <div className="flex flex-wrap gap-3">
          {stores.map((s) => (
            <ButtonLink key={s.href} href={s.href} variant="inverse" size="lg">
              <s.icon className="size-5" aria-hidden /> {s.label}
            </ButtonLink>
          ))}
        </div>
      ) : (
        <p
          data-placeholder="app-store-links"
          className="inline-block rounded-2xl border-2 border-dashed border-white/50 px-5 py-3 text-[16px] font-medium text-white"
        >
          Download links for the TroSky app will be added here.
        </p>
      )}
    </ClosingCta>
  );
}
