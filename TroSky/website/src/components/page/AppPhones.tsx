import Image from "next/image";
import { IPhone } from "@/components/page/IPhone";
import { appScreens, type Picture } from "@/content/pictures";
import { cn } from "@/lib/cn";

const phones: { picture: Picture; className: string }[] = [
  { picture: appScreens.searchResults, className: "z-0 translate-y-8 -rotate-6" },
  { picture: appScreens.chooseSeat, className: "z-10" },
  { picture: appScreens.homeWithSos, className: "z-0 translate-y-8 rotate-6" },
];

/**
 * Three screens of the real TroSky app in iPhones, fanned out side by side.
 * Placed at the bottom of a box with overflow hidden, so the phones run off
 * its lower edge. Loaded lazily: it sits at the end of the page.
 */
export function AppPhones({ className }: { className?: string }) {
  return (
    <div className={cn("flex items-start justify-center", className)}>
      {phones.map(({ picture, className: tilt }, i) => (
        <IPhone key={picture.alt} className={cn("relative w-[36%] max-w-55 shrink-0", i > 0 && "-ml-[6%]", tilt)}>
          <Image
            src={picture.src}
            alt={picture.alt}
            sizes="(min-width: 1024px) 220px, 36vw"
            placeholder="blur"
            className="block h-auto w-full"
          />
        </IPhone>
      ))}
    </div>
  );
}
